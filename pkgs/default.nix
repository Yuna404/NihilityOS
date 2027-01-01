inputs: final: _prev:

let
  inherit (final.stdenv.hostPlatform) system;
  fromFlake = name: inputs.${name}.packages.${system};
in
{
  # ---- Scripts ---- #
  # Each one is a file of scripts/ with the programs it needs.
  bcd-sys = final.callPackage ./bcd-sys.nix { };
  boot-rescue = final.callPackage ./boot-rescue.nix { };
  boot-splash = final.callPackage ./boot-splash.nix { };
  config-backup = final.callPackage ./config-backup.nix { };
  disk-automount = final.callPackage ./disk-automount.nix { };
  follow-shell = final.callPackage ./follow-shell.nix { };
  game-performance = final.callPackage ./game-performance.nix { };
  good-night = final.callPackage ./good-night.nix { };
  gpu-reset = final.callPackage ./gpu-reset.nix { };
  install-boot = final.callPackage ./install-boot.nix {
    installer = null;
    limit = null;
    esp = null;
  };
  keep-default-apps = final.callPackage ./keep-default-apps.nix { };
  nihilityos-shell = final.callPackage ./nihilityos-shell.nix { };
  nvidia-gpu-watchdog = final.callPackage ./nvidia-gpu-watchdog.nix { };
  prepare-update = final.callPackage ./prepare-update.nix { };
  steam-theme-lite = final.callPackage ./steam-theme-lite.nix { };
  sync-home-paths = final.callPackage ./sync-home-paths.nix { };
  windows-boot = final.callPackage ./windows-boot.nix { };

  # ---- Flakes ---- #
  # Packages that come from the inputs of flake.nix, used as pkgs.flakes.<name>.
  flakes = {
    ardia = (fromFlake "ardia").default;
    dux-gop = (fromFlake "dux-gop").default;
    underterm = final.callPackage ./underterm.nix { inherit fromFlake; };
  };
}
