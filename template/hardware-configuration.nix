# The installer replaces this file with the hardware of your computer.
{
  fileSystems."/" = {
    device = "/dev/disk/by-label/NihilityOS";
    fsType = "btrfs";
    options = [ "subvol=@" ];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/NIHILITY";
    fsType = "vfat";
  };
}
