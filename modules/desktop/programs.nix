{ ... }:

{
  programs = {
    # ---- Terminal ---- #
    fish.enable = true;
    git.enable = true;

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    # ---- Apps Not Made For NixOS ---- #
    # nix-ld runs downloaded programs, appimage runs .AppImage files.
    nix-ld.enable = true;

    appimage = {
      enable = true;
      binfmt = true;
    };

    # ---- Desktop ---- #
    dconf.enable = true;
  };

  # ---- Flatpak ---- #
  # Nihility Center adds the apps. A Flatpak that is not in a list is uninstalled.
  services.flatpak = {
    enable = true;
    uninstallUnmanaged = true;
    update.auto.enable = true;
  };
}
