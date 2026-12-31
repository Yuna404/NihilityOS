{ pkgs, ... }:

{
  # ---- Filesystems ---- #
  boot.supportedFilesystems = [
    "xfs"
    "ntfs"
    "ext4"
    "ntfs3"
    "btrfs"
    "exfat"
  ];

  environment.systemPackages = [ pkgs.exfatprogs ];

  # ---- USB Drives ---- #
  services.gvfs.enable = true;
  services.udisks2.enable = true;

  # ---- SSD ---- #
  services.fstrim = {
    enable = true;
    interval = "weekly";
  };

  # NVMe disks sort their requests themselves, no scheduler is needed.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"
  '';
}
