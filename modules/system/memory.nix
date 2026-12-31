{ ... }:

{
  # ---- ZRAM ---- #
  # Compressed swap kept in RAM, much faster than swap on a disk.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 40;
    priority = 100;
  };

  # zram already compresses the swap.
  boot.kernelParams = [ "zswap.enabled=0" ];

  boot.kernel.sysctl = {
    # ---- Swap ---- #
    # zram is fast, so unused memory can go there early.
    "vm.swappiness" = 150;
    "vm.page-cluster" = 0;

    # ---- Disk Writes ---- #
    # Writes small amounts often, a big copy does not freeze the desktop.
    "vm.dirty_bytes" = 268435456;
    "vm.dirty_background_bytes" = 67108864;
    "vm.vfs_cache_pressure" = 50;

    # ---- Games ---- #
    # Some games crash with the default limit.
    "vm.max_map_count" = 1048576;
  };

  # ---- Out Of Memory ---- #
  # Closes the heaviest app before the memory is full, never the desktop.
  systemd.oomd.enable = false;

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
    extraArgs = [
      "-g"
      "--avoid"
      "^[.]?(niri|umbriel|dms|noctalia|quickshell|dfiles|luciole|dcal|pipewire|pipewire-pulse|wireplumber|dbus-broker|greetd)(-w.*)?$"
    ];
  };
}
