{ config, lib, ... }:

{
  # ---- Mount Options ---- #
  # Every btrfs disk of hardware-configuration.nix gets these options.
  options.fileSystems = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        { config, ... }:
        {
          config.options = lib.mkIf (config.fsType == "btrfs") [
            "compress=zstd:1"
            "noatime"
          ];
        }
      )
    );
  };

  # ---- Scrub ---- #
  # Checks the files for errors every month.
  config.services.btrfs.autoScrub = lib.mkIf (config.fileSystems."/".fsType == "btrfs") {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };
}
