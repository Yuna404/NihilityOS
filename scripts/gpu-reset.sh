# ---- Options ---- #
auto_mode=0
no_reboot=0
no_lact=0
check_only=0
reason="manual"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --auto)
      auto_mode=1
      ;;
    --no-reboot)
      no_reboot=1
      ;;
    --no-lact)
      no_lact=1
      ;;
    --check)
      check_only=1
      ;;
    --reason)
      shift
      if [ "$#" -eq 0 ] || [ -z "${1:-}" ]; then
        echo "gpu-reset: --reason requires a non-empty argument" >&2
        exit 2
      fi
      reason="$1"
      ;;
    --reason=*)
      reason="${1#--reason=}"
      if [ -z "$reason" ]; then
        echo "gpu-reset: --reason requires a non-empty argument" >&2
        exit 2
      fi
      ;;
    *)
      echo "gpu-reset: unknown argument: $1" >&2
      echo "usage: gpu-reset [--auto] [--no-reboot] [--no-lact] [--reason TEXT] [--check]" >&2
      exit 2
      ;;
  esac
  shift
done

# ---- State ---- #
# What was found or stopped, to put it back at the end.
pci=""
audio_pci=""
drm_nodes=()
unbound_vts=()
console_released=0
rebooting=0
had_openrgb=0
had_lactd=0
had_persistenced=0
had_i2c_nvidia=0
tier1_started_ui=0

# ---- Helpers ---- #
log() {
  echo "gpu-reset: $*"
}

mark_done() {
  local ts
  ts=$(date +%s)
  echo "$ts" > /run/nvidia-gpu-reset.done
  echo "$ts" > /run/nvidia-gpu-reset.last
}

unit_loaded() {
  local state
  state=$(systemctl show "$1" -p LoadState --value 2>/dev/null || echo "not-found")
  [ "$state" = "loaded" ]
}

unit_active() {
  systemctl is-active --quiet "$1" 2>/dev/null
}

# ---- Detection ---- #
# Finds the card, checks its health and lists the programs that use it.
detect_gpu_pci() {
  local d v c cand node
  pci=""
  audio_pci=""
  drm_nodes=()
  for d in /sys/bus/pci/devices/*; do
    [ -e "$d/vendor" ] || continue
    v=$(cat "$d/vendor" 2>/dev/null || true)
    c=$(cat "$d/class" 2>/dev/null || true)
    if [ "$v" = "0x10de" ] && [[ "$c" == 0x03* ]]; then
      pci=$(basename "$d")
      cand="${pci%.*}.1"
      if [ -e "/sys/bus/pci/devices/$cand" ]; then
        audio_pci="$cand"
      fi
      if [ -d "$d/drm" ]; then
        for node in "$d/drm"/card[0-9]* "$d/drm"/renderD[0-9]*; do
          [ -e "$node" ] || continue
          drm_nodes+=("/dev/dri/$(basename "$node")")
        done
      fi
      break
    fi
  done
}

gpu_nvml_healthy() {
  local out line action action_norm temp pstate has_card=0 n
  if ! grep -q '^nvidia_drm ' /proc/modules; then
    log "health check failed: nvidia_drm not loaded"
    return 1
  fi

  for n in "${drm_nodes[@]}"; do
    if [[ "$n" == /dev/dri/card* ]] && [ -e "$n" ]; then
      has_card=1
      break
    fi
  done
  if [ "$has_card" -eq 0 ] && ! compgen -G '/dev/dri/card*' >/dev/null; then
    log "health check failed: no /dev/dri/card* node"
    return 1
  fi

  if ! out=$(timeout 10 nvidia-smi --query-gpu=gpu_recovery_action,temperature.gpu,pstate --format=csv,noheader 2>&1); then
    log "health check failed: nvidia-smi query error: $out"
    return 1
  fi

  line=$(head -n 1 <<< "$out")
  IFS=',' read -r action temp pstate <<< "$line"
  action=$(tr -d '[:space:]' <<< "${action:-}")
  action_norm="${action,,}"
  temp=$(tr -d '[:space:]' <<< "${temp:-}")
  pstate=$(tr -d '[:space:]' <<< "${pstate:-}")
  log "health query: recovery_action=$action temp=$temp pstate=$pstate"

  case "$action_norm" in
    *gpureset*|*nodereboot*|*drainp2p*|*drainandreset*|*resetrequired*)
      log "health check failed: GPU requires recovery ($action)"
      return 1
      ;;
  esac

  if [[ "$temp" =~ ^[0-9]+(\.[0-9]+)?$ ]] && [[ "$pstate" =~ ^P[0-9]+$ ]]; then
    return 0
  fi
  return 1
}

is_bus_drop() {
  local v=""
  case "$reason" in
    *79*|*[Bb][Uu][Ss]*)
      return 0
      ;;
  esac
  if [ -z "$pci" ] || [ ! -r "/sys/bus/pci/devices/$pci/vendor" ]; then
    return 0
  fi
  v=$(cat "/sys/bus/pci/devices/$pci/vendor" 2>/dev/null || true)
  if [ -z "$v" ] || [ "$v" = "0xffff" ]; then
    return 0
  fi
  return 1
}

gpu_holder_pids() {
  local raw tok targets=()
  targets=(/dev/nvidia*)
  if [ "${#drm_nodes[@]}" -gt 0 ]; then
    targets+=("${drm_nodes[@]}")
  else
    targets+=(/dev/dri/*)
  fi
  targets+=(/dev/fb*)
  raw=$(fuser "${targets[@]}" 2>/dev/null || true)
  for tok in $raw; do
    [[ "$tok" =~ ^[0-9]+$ ]] || continue
    if [ "$tok" -ne 1 ] && [ "$tok" -ne "$$" ]; then
      echo "$tok"
    fi
  done | sort -un
}

describe_pids() {
  local p comm state out=""
  for p in "$@"; do
    [ -d "/proc/$p" ] || continue
    comm=$(cat "/proc/$p/comm" 2>/dev/null || echo "?")
    state=$(awk '/^State:/ {print $2}' "/proc/$p/status" 2>/dev/null || echo "?")
    out="$out $p($comm:$state)"
  done
  echo "${out# }"
}

log_module_refcnts() {
  local mod rc
  for mod in i2c_nvidia_gpu nvidia_drm nvidia_modeset nvidia_uvm nvidia_peermem nvidia; do
    if [ -r "/sys/module/$mod/refcnt" ]; then
      rc=$(cat "/sys/module/$mod/refcnt" 2>/dev/null || echo "?")
      log "refcnt $mod=$rc"
    fi
  done
}

# ---- Console And Login ---- #
# The text console and systemd-logind also hold the card.
release_console_and_logind() {
  local vt fd_left
  if [ "$console_released" -eq 0 ]; then
    for vt in /sys/class/vtconsole/vtcon*; do
      [ -e "$vt/name" ] || continue
      if grep -qi 'frame buffer' "$vt/name" && [ "$(cat "$vt/bind" 2>/dev/null || echo 0)" = "1" ]; then
        if echo 0 > "$vt/bind" 2>/dev/null; then
          unbound_vts+=("$vt")
        else
          log "warning: failed to unbind $vt"
        fi
      fi
    done
    console_released=1
  fi

  # PID 1 holds DRM FDs in systemd-logind's FDSTORE, blocking nvidia_drm unload.
  timeout 8 systemctl stop systemd-logind.service || true
  systemctl clean --what=fdstore systemd-logind.service 2>/dev/null || true
  fd_left=$(systemctl show systemd-logind.service -p NFileDescriptorStore --value 2>/dev/null || echo "?")
  log "stopped systemd-logind and cleared fdstore (remaining=$fd_left)"
}

restore_console_and_logind() {
  local vt
  if [ "${#unbound_vts[@]}" -gt 0 ]; then
    for vt in "${unbound_vts[@]}"; do
      echo 1 > "$vt/bind" 2>/dev/null || log "warning: failed to rebind $vt"
    done
    unbound_vts=()
  fi
  console_released=0

  systemctl start systemd-logind.service || log "warning: failed to start systemd-logind.service"
  for _ in 1 2 3 4 5; do
    if systemctl is-active --quiet systemd-logind.service; then
      return 0
    fi
    sleep 1
  done
  log "warning: systemd-logind.service did not become active in 5s"
}

cleanup() {
  local rc=$?
  if [ "$console_released" -eq 1 ] && [ "$rebooting" -eq 0 ]; then
    log "cleanup trap: restoring console and systemd-logind"
    restore_console_and_logind || true
  fi
  return "$rc"
}

# ---- Services And Programs ---- #
# Closes everything that uses the card.
record_optional_services() {
  if unit_loaded openrgb.service && unit_active openrgb.service; then
    had_openrgb=1
  fi
  if unit_loaded lactd.service && unit_active lactd.service; then
    had_lactd=1
  fi
  if unit_loaded nvidia-persistenced.service && unit_active nvidia-persistenced.service; then
    had_persistenced=1
  fi
  if grep -q '^i2c_nvidia_gpu ' /proc/modules; then
    had_i2c_nvidia=1
  fi
  log "active before reset: openrgb=$had_openrgb lactd=$had_lactd persistenced=$had_persistenced i2c_nvidia_gpu=$had_i2c_nvidia"
}

stop_optional_services() {
  local svcs=()
  if unit_loaded display-manager.service; then
    svcs+=(display-manager.service)
  fi
  if [ "$had_lactd" -eq 1 ] && unit_loaded lactd.service; then
    svcs+=(lactd.service)
  fi
  if [ "$had_openrgb" -eq 1 ] && unit_loaded openrgb.service; then
    svcs+=(openrgb.service)
  fi
  if [ "$had_persistenced" -eq 1 ] && unit_loaded nvidia-persistenced.service; then
    svcs+=(nvidia-persistenced.service)
  fi
  if [ "${#svcs[@]}" -gt 0 ]; then
    timeout 10 systemctl stop "${svcs[@]}" || true
  fi
}

kill_and_wait_holders() {
  local uids uid pids=() elapsed=0 err
  log "stopping graphical session, user managers, and active GPU daemons..."
  stop_optional_services

  uids=$(loginctl list-users --no-legend 2>/dev/null | awk '{print $1}' || true)
  for uid in $uids; do
    [[ "$uid" =~ ^[0-9]+$ ]] || continue
    log "stopping user@$uid.service to prevent desktop respawn"
    timeout 10 systemctl stop "user@$uid.service" || true
  done

  timeout 8 loginctl terminate-seat seat0 || true

  mapfile -t pids < <(gpu_holder_pids)
  if [ "${#pids[@]}" -gt 0 ]; then
    log "sending TERM to GPU holders: $(describe_pids "${pids[@]}")"
    kill -TERM "${pids[@]}" 2>/dev/null || true
  fi
  sleep 2

  # Wait up to 40s for D-state GPU processes to unwind NVIDIA's 7s RC watchdog cycles.
  while [ "$elapsed" -lt 40 ]; do
    mapfile -t pids < <(gpu_holder_pids)
    if [ "${#pids[@]}" -eq 0 ]; then
      break
    fi
    if [ $((elapsed % 4)) -eq 0 ]; then
      log "waiting for GPU holders (${elapsed}s/40s): $(describe_pids "${pids[@]}")"
    fi
    kill -KILL "${pids[@]}" 2>/dev/null || true
    sleep 2
    elapsed=$((elapsed + 2))
  done

  mapfile -t pids < <(gpu_holder_pids)
  if [ "${#pids[@]}" -gt 0 ]; then
    log "warning: GPU holders still present after 40s: $(describe_pids "${pids[@]}")"
  fi

  release_console_and_logind
  if ! err=$(udevadm settle --timeout=3 2>&1); then
    log "warning: udevadm settle failed: $err"
  fi
}

# ---- Driver ---- #
unload_nvidia_modules() {
  local attempt mod err all_gone pids=()
  local mods=(i2c_nvidia_gpu nvidia_drm nvidia_modeset nvidia_uvm nvidia_peermem nvidia)

  for attempt in 1 2 3 4 5 6 7 8 9 10; do
    all_gone=1
    for mod in "${mods[@]}"; do
      if ! grep -q "^${mod} " /proc/modules; then
        continue
      fi
      if ! err=$(timeout 10 modprobe -r "$mod" 2>&1); then
        log "modprobe -r $mod attempt $attempt failed: $err"
        all_gone=0
      fi
    done

    if [ "$all_gone" -eq 1 ]; then
      log "unloaded NVIDIA kernel modules (attempt $attempt)"
      return 0
    fi

    # Re-clear fdstore in case D-Bus restarted logind while waiting.
    if [ "$attempt" -eq 3 ] || [ "$attempt" -eq 6 ]; then
      release_console_and_logind
    fi
    sleep 1
  done

  log_module_refcnts
  mapfile -t pids < <(gpu_holder_pids)
  if [ "${#pids[@]}" -gt 0 ]; then
    log "remaining GPU holders after unload failure: $(describe_pids "${pids[@]}")"
  fi
  return 1
}

load_nvidia_modules() {
  local mod err
  local mods=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)
  if [ "$had_i2c_nvidia" -eq 1 ]; then
    mods+=(i2c_nvidia_gpu)
  fi

  log "reloading NVIDIA kernel modules sequentially..."
  # modprobe accepts only one module per invocation (extra args are module options).
  for mod in "${mods[@]}"; do
    if ! err=$(timeout 20 modprobe "$mod" 2>&1); then
      log "modprobe $mod failed: $err"
      return 1
    fi
  done

  udevadm settle --timeout=5 || true
  detect_gpu_pci
  return 0
}

# ---- Card Reset ---- #
# Restarts the card itself, through the PCI port.
pci_reset_with_method() {
  local method="$1"
  local dev_dir="/sys/bus/pci/devices/$pci"
  local method_file="$dev_dir/reset_method"
  local reset_file="$dev_dir/reset"
  local orig_method="flr bus"
  local audio_driver=""
  local err rc=0

  if [ -z "$pci" ] || [ ! -e "$reset_file" ]; then
    log "PCI reset sysfs node missing for ${pci:-none}"
    return 1
  fi

  if [ -r "$method_file" ]; then
    orig_method=$(cat "$method_file" 2>/dev/null || echo "flr bus")
  fi

  if [ "$method" = "bus" ] && [ -n "$audio_pci" ] && [ -e "/sys/bus/pci/devices/$audio_pci/driver" ]; then
    audio_driver=$(readlink -f "/sys/bus/pci/devices/$audio_pci/driver")
    log "unbinding sibling audio $audio_pci from $audio_driver"
    # shellcheck disable=SC2016
    if ! err=$(sh -c 'echo "$1" > "$2/unbind"' _ "$audio_pci" "$audio_driver" 2>&1); then
      log "warning: audio unbind failed: $err"
      audio_driver=""
    fi
  fi

  if [ -w "$method_file" ]; then
    # shellcheck disable=SC2016
    if ! err=$(sh -c 'echo "$1" > "$2"' _ "$method" "$method_file" 2>&1); then
      log "warning: failed to set reset_method=$method: $err"
    fi
  fi

  log "triggering PCIe $method reset on $pci"
  # shellcheck disable=SC2016
  if ! err=$(timeout 15 sh -c 'echo 1 > "$1"' _ "$reset_file" 2>&1); then
    log "PCIe $method reset failed: $err"
    rc=1
  fi
  sleep 2

  if [ -w "$method_file" ]; then
    # shellcheck disable=SC2016
    sh -c 'echo "$1" > "$2"' _ "$orig_method" "$method_file" 2>/dev/null || true
  fi

  if [ -n "$audio_driver" ] && [ -w "$audio_driver/bind" ] && [ ! -e "/sys/bus/pci/devices/$audio_pci/driver" ]; then
    log "rebinding sibling audio $audio_pci"
    # shellcheck disable=SC2016
    if ! err=$(sh -c 'echo "$1" > "$2/bind"' _ "$audio_pci" "$audio_driver" 2>&1); then
      log "warning: audio rebind failed: $err"
    fi
  fi

  return "$rc"
}

pci_remove_and_rescan() {
  local dev drv err
  for dev in "$audio_pci" "$pci"; do
    [ -n "$dev" ] || continue
    if [ -e "/sys/bus/pci/devices/$dev/driver" ]; then
      drv=$(readlink -f "/sys/bus/pci/devices/$dev/driver")
      log "unbinding $dev from $drv before PCI remove"
      # shellcheck disable=SC2016
      timeout 10 sh -c 'echo "$1" > "$2/unbind"' _ "$dev" "$drv" 2>/dev/null || true
    fi
    if [ -w "/sys/bus/pci/devices/$dev/remove" ]; then
      log "removing PCI device $dev"
      # shellcheck disable=SC2016
      if ! err=$(timeout 15 sh -c 'echo 1 > "$1"' _ "/sys/bus/pci/devices/$dev/remove" 2>&1); then
        log "warning: PCI remove failed for $dev: $err"
      fi
    fi
  done

  sleep 2
  log "rescanning PCI bus"
  # shellcheck disable=SC2016
  if ! err=$(timeout 15 sh -c 'echo 1 > /sys/bus/pci/rescan' 2>&1); then
    log "PCI rescan failed: $err"
    return 1
  fi
  sleep 2
  udevadm settle --timeout=5 || true
  detect_gpu_pci
  log "after rescan: PCI=${pci:-none} audio=${audio_pci:-none} drm=${drm_nodes[*]:-none}"
  [ -n "$pci" ]
}

# ---- Login Screen ---- #
# Niri draws the one of DMS, Noctalia has its own. The others come from Nihility Store: their session is enough.
greeter_running() {
  pgrep -x '[.]?(niri|quickshell|dms-greeter|noctalia-greete|umbriel)(-w.*)?' >/dev/null 2>&1 \
    || loginctl list-sessions --no-legend 2>/dev/null | grep -qw greeter
}

start_and_verify_greeter() {
  local verify_since kerr i ready=0
  verify_since=$(date +%s)

  if ! unit_loaded display-manager.service; then
    log "verification failed: display-manager.service not loaded"
    return 1
  fi

  systemctl reset-failed display-manager.service 2>/dev/null || true
  chvt 1 2>/dev/null || log "warning: chvt 1 failed"

  if [ "$had_persistenced" -eq 1 ] && unit_loaded nvidia-persistenced.service; then
    systemctl start nvidia-persistenced.service || log "warning: failed to start nvidia-persistenced.service"
  fi
  if [ "$had_openrgb" -eq 1 ] && unit_loaded openrgb.service; then
    systemctl start openrgb.service || log "warning: failed to start openrgb.service"
  fi

  if unit_loaded lactd.service; then
    if [ "$auto_mode" -eq 0 ] && [ "$no_lact" -eq 0 ]; then
      rm -f /run/nvidia-gpu-reset.lact-paused
      if [ "$had_lactd" -eq 1 ]; then
        systemctl start lactd.service || log "warning: failed to start lactd.service"
      fi
    else
      # Keep stock safe clocks after crash recovery so an unstable OC cannot re-crash immediately.
      touch /run/nvidia-gpu-reset.lact-paused
      log "keeping lactd.service stopped (stock safe clocks; restart manually with sudo systemctl start lactd)"
    fi
  fi

  if ! systemctl start display-manager.service; then
    log "verification failed: display-manager.service failed to start"
    return 1
  fi

  for i in 1 2 3 4 5 6 7 8; do
    sleep 1
    if systemctl is-active --quiet display-manager.service && greeter_running; then
      ready=1
      break
    fi
    log "waiting for greeter/compositor (${i}s/8s)..."
  done

  if [ "$ready" -eq 0 ]; then
    log "verification failed: login screen not running after 8s"
    return 1
  fi

  kerr=$(journalctl -k --since "@$verify_since" -o cat 2>/dev/null | grep -E 'NV_ERR_RESET_REQUIRED|NVRM: Xid.* (79|119|120|154),|GPU has fallen off|(niri|noctalia-greete|umbriel)\[[0-9]+\]: segfault' | head -n 5 || true)
  if [ -n "$kerr" ]; then
    log "verification failed: new kernel GPU error after greeter start: $kerr"
    return 1
  fi

  if ! gpu_nvml_healthy; then
    log "verification failed: NVML unhealthy after greeter start"
    return 1
  fi

  return 0
}

# ---- Read-Only Check ---- #
# gpu-reset --check stops here and changes nothing.
if [ "$check_only" -eq 1 ]; then
  detect_gpu_pci
  log "check: PCI=${pci:-none} audio=${audio_pci:-none} drm=${drm_nodes[*]:-none}"
  if [ -z "$pci" ]; then
    log "check failed: no NVIDIA display PCI device found"
    exit 1
  fi
  if [ ! -r "/sys/bus/pci/devices/$pci/vendor" ]; then
    log "check failed: PCI vendor node unreadable for $pci"
    exit 1
  fi
  pci_vendor=$(cat "/sys/bus/pci/devices/$pci/vendor" 2>/dev/null || true)
  if [ -z "$pci_vendor" ] || [ "$pci_vendor" = "0xffff" ]; then
    log "check failed: PCI device $pci fell off the bus (vendor=${pci_vendor:-empty})"
    exit 1
  fi
  if [ -r "/sys/bus/pci/devices/$pci/reset_method" ]; then
    rm_methods=$(cat "/sys/bus/pci/devices/$pci/reset_method" 2>/dev/null || echo "unknown")
    log "check: reset_method=$rm_methods"
  fi
  if gpu_nvml_healthy; then
    log "check: GPU healthy"
    exit 0
  fi
  log "check failed: GPU unhealthy"
  exit 1
fi

# ---- Safety ---- #
# Needs root, runs once at a time. An automatic reset waits two minutes after the last one.
if [ "$(id -u)" -ne 0 ]; then
  echo "gpu-reset: must be run as root (sudo gpu-reset)" >&2
  exit 1
fi

exec 9>/run/nvidia-gpu-reset.lock
if ! flock -n 9; then
  log "recovery already in progress"
  exit 0
fi

now=$(date +%s)
if [ "$auto_mode" -eq 1 ]; then
  uptime_s=$(cut -d. -f1 /proc/uptime)
  if [ "$uptime_s" -lt 30 ]; then
    log "ignoring trigger during early boot (uptime ${uptime_s}s)"
    exit 0
  fi
  if [ -f /run/nvidia-gpu-reset.last ]; then
    last=$(cat /run/nvidia-gpu-reset.last 2>/dev/null || echo 0)
    if [[ "$last" =~ ^[0-9]+$ ]] && [ $((now - last)) -lt 120 ]; then
      log "cooldown active ($((now - last))s < 120s), skipping"
      exit 0
    fi
  fi
fi
echo "$now" > /run/nvidia-gpu-reset.last

trap cleanup EXIT

# ---- Recovery ---- #
# Up to three attempts, from the softest to the hardest, then a clean reboot.
log "starting recovery (reason=$reason auto=$auto_mode no_reboot=$no_reboot no_lact=$no_lact)"
log "syncing filesystems before GPU recovery..."
sync

detect_gpu_pci
log "detected NVIDIA GPU PCI=${pci:-none} audio=${audio_pci:-none} drm=${drm_nodes[*]:-none}"
record_optional_services

bus_drop=0
if is_bus_drop; then
  bus_drop=1
  log "bus drop condition detected; skipping Tier 1 FLR and jumping straight to Tier 2"
fi

kill_and_wait_holders

unloaded=0
if unload_nvidia_modules; then
  unloaded=1
fi

# Tier 1: unload modules + PCIe FLR + reload + verify greeter.
if [ "$unloaded" -eq 1 ] && [ "$bus_drop" -eq 0 ]; then
  log "=== Tier 1: PCIe FLR ==="
  if pci_reset_with_method flr && load_nvidia_modules; then
    restore_console_and_logind
    tier1_started_ui=1
    if gpu_nvml_healthy && start_and_verify_greeter; then
      log "Tier 1 (FLR) recovered GPU and verified greeter"
      mark_done
      exit 0
    fi
  else
    restore_console_and_logind
  fi
  log "Tier 1 (FLR) did not fully recover GPU; escalating to Tier 2"
fi

# Tier 2: Secondary Bus Reset (or PCI remove/rescan on bus drop / bus reset failure).
if [ "$unloaded" -eq 1 ]; then
  log "=== Tier 2: PCIe Secondary Bus Reset / Remove+Rescan ==="
  if [ "$tier1_started_ui" -eq 1 ]; then
    kill_and_wait_holders
  else
    stop_optional_services
    release_console_and_logind
  fi

  if unload_nvidia_modules; then
    tier2_reset_ok=0
    if [ "$bus_drop" -eq 0 ] && pci_reset_with_method bus; then
      tier2_reset_ok=1
    else
      log "Tier 2: running PCIe remove + rescan"
      if pci_remove_and_rescan; then
        tier2_reset_ok=1
      fi
    fi

    if [ "$tier2_reset_ok" -eq 1 ] && load_nvidia_modules; then
      restore_console_and_logind
      if gpu_nvml_healthy && start_and_verify_greeter; then
        log "Tier 2 recovered GPU and verified greeter"
        mark_done
        exit 0
      fi
    fi
  else
    log "Tier 2: could not unload modules"
  fi
  restore_console_and_logind
  log "Tier 2 did not recover GPU"
else
  # Tier 3: nvidia-smi --gpu-reset fallback when modules could not be unloaded.
  restore_console_and_logind
  log "=== Tier 3: nvidia-smi --gpu-reset fallback ==="
  if [ -n "$pci" ]; then
    reset_out=""
    if reset_out=$(timeout 20 nvidia-smi --gpu-reset -i "$pci" 2>&1); then
      log "nvidia-smi --gpu-reset output: $reset_out"
      if gpu_nvml_healthy && start_and_verify_greeter; then
        log "Tier 3 (nvidia-smi --gpu-reset) recovered GPU and verified greeter"
        mark_done
        exit 0
      fi
    else
      log "nvidia-smi --gpu-reset failed: $reset_out"
    fi
  fi
fi

restore_console_and_logind
mark_done
if [ "$no_reboot" -eq 1 ]; then
  log "GPU recovery failed (--no-reboot set); leaving console accessible"
  exit 1
fi

log "GPU recovery failed (hardware/GSP wedged); initiating clean reboot to protect filesystems"
rebooting=1
sync
systemctl reboot --no-block || true
