{
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Session ---- #
  # Shared by every desktop.
  services = {
    speechd.enable = false;
    gnome.gnome-keyring.enable = true;
  };

  # ---- Autostart ---- #
  # Starts the apps of ~/.config/autostart when the desktop does not do it.
  services.xserver.desktopManager.runXdgAutostartIfNone = true;

  # ---- Portals ---- #
  xdg.portal = {
    xdgOpenUsePortal = true;
  }
  # Flatpak needs one, even after the last desktop of Nihility Store was removed: the system could not be built.
  // lib.optionalAttrs (vars.shell == "none") {
    enable = lib.mkDefault true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = lib.mkDefault "gtk";
  };

  # ---- Wayland ---- #
  # Electron and Java apps.
  environment.variables = {
    EDITOR = "nano";
    NIXOS_OZONE_WL = "1";
    _JAVA_AWT_WM_NONREPARENTING = "1";
  };

  # ---- Tools ---- #
  environment.systemPackages = with pkgs; [
    xdg-utils
    wl-clipboard
  ];
}
