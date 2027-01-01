{ lib, vars, ... }:

{
  imports = [
    # ---- System ---- #
    ./system/nix.nix
    ./system/boot.nix
    ./system/boot-rescue.nix
    ./system/splash.nix
    ./system/kernel.nix
    ./system/memory.nix
    ./system/storage.nix
    ./system/btrfs.nix
    ./system/network.nix
    ./system/region.nix
    ./system/distro.nix
    ./system/user.nix
    ./system/logs.nix
    ./system/home.nix

    # ---- Hardware ---- #
    ./hardware/audio.nix
    ./hardware/graphics.nix
    ./hardware/peripherals.nix
    ./hardware/wireless.nix

    # ---- Desktop ---- #
    ./desktop/session.nix
    ./desktop/fonts.nix
    ./desktop/programs.nix
    ./desktop/nihility-center.nix

    # ---- Services ---- #
    ./services/disk-automount.nix
    ./services/prefix-dedupe.nix
    ./services/prepare-update.nix

    # ---- Gaming ---- #
    ./gaming/steam.nix
    ./gaming/steam-theme.nix
    ./gaming/hardware.nix
    ./gaming/good-night.nix

    # ---- Computer Type ---- #
    ./profiles/${vars.profile}.nix
  ]
  # ---- Choices From vars.nix ---- #
  ++ map (name: ./gpu/${name}.nix) vars.gpu
  # Without it, the desktop and the login screen come from Nihility Store.
  ++ lib.optionals (vars.shell != "none") [
    ./compositors/umbriel.nix
    ./shells/${vars.shell}.nix
    ./apps/dux.nix
    ./apps/env.nix
    ./apps/tools.nix
  ]
  ++ lib.optional (vars.shell == "dms" && vars.dotfiles) ./shells/dms-plugins.nix;

  # ---- Version ---- #
  # First NixOS version installed on this computer, never change it.
  system.stateVersion = vars.stateVersion;
  nixpkgs.hostPlatform = "x86_64-linux";
}
