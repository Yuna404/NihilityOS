declare -A hits=()
last_trigger=0

# ---- Old Messages ---- #
# True when the message is older than the last reset.
is_stale_event() {
  local line="$1" event_time done_time
  line="${line#"${line%%[![:space:]]*}"}"
  event_time="${line%%.*}"
  [[ "$event_time" =~ ^[0-9]+$ ]] || return 1
  [ -f /run/nvidia-gpu-reset.done ] || return 1

  done_time=$(cat /run/nvidia-gpu-reset.done 2>/dev/null || echo 0)
  [[ "$done_time" =~ ^[0-9]+$ ]] && [ "$event_time" -le $((done_time + 3)) ]
}

# ---- Repeated Messages ---- #
# repeated <name> <count>: true when it happened <count> times in 30 seconds.
repeated() {
  local name="$1" count="$2" now time recent=()
  now=$(date +%s)
  for time in ${hits[$name]:-}; do
    if [ $((now - time)) -le 30 ]; then
      recent+=("$time")
    fi
  done
  recent+=("$now")

  if [ "${#recent[@]}" -ge "$count" ]; then
    hits[$name]=""
    return 0
  fi
  hits[$name]="${recent[*]}"
  return 1
}

# ---- Recovery ---- #
# Waits two minutes between two resets.
trigger_recovery() {
  local reason="$1" line="$2" now
  if is_stale_event "$line"; then
    return 0
  fi
  now=$(date +%s)
  if [ "$last_trigger" -gt 0 ] && [ $((now - last_trigger)) -lt 120 ]; then
    return 0
  fi

  echo "nvidia-gpu-watchdog: detected fatal GPU crash ($reason); launching gpu-reset --auto"
  gpu-reset --auto --reason "$reason" || true
  last_trigger=$(date +%s)
}

# ---- Kernel Messages ---- #
# Xid numbers are the error codes of the NVIDIA driver.
while IFS= read -r line; do
  case "$line" in
    *NV_ERR_RESET_REQUIRED*)
      trigger_recovery "NV_ERR_RESET_REQUIRED" "$line"
      ;;
    *"NVRM: Xid"*" 154,"*)
      case "$line" in
        *"PF FLR"* | *"Node Reboot"* | *[Rr]eset*)
          trigger_recovery "Xid 154 recovery required" "$line"
          ;;
      esac
      ;;
    *"NVRM: Xid"*" 79,"* | *"GPU has fallen off the bus"*)
      trigger_recovery "Xid 79 bus drop" "$line"
      ;;
    *"NVRM: Xid"*" 120,"*)
      trigger_recovery "Xid 120 GSP error" "$line"
      ;;
    *"NVRM: Xid"*" 119,"*)
      if ! is_stale_event "$line" && repeated xid119 2; then
        trigger_recovery "Xid 119 GSP timeout x2" "$line"
      fi
      ;;
    *"kwdtWatchdog_IMPL: RC watchdog: GPU is probably locked"*)
      if ! is_stale_event "$line" && repeated locked 3; then
        trigger_recovery "RC watchdog locked x3" "$line"
      fi
      ;;
  esac
done < <(journalctl -k -f -n 0 -o short-unix)
