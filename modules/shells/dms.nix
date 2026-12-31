{
  lib,
  pkgs,
  vars,
  ...
}:

{
  programs = {
    # ---- Shell ---- #
    # Bar, notifications and settings. Dux Calendar replaces its own calendar.
    dank-material-shell = {
      enable = true;
      enableCalendarEvents = false;
      systemd = {
        enable = true;
        target = "graphical-session.target";
      };
    };

    dank-calendar.enable = true;

    # ---- Files ---- #
    dux-files = {
      enable = true;
      systemd.enable = false;
      portal.enable = true;
    };

    # ---- Login Screen ---- #
    # Always runs on Niri, whatever the desktop.
    dms-greeter = {
      enable = true;
      compositor.name = "niri";
      configHome = "/home/${vars.username}";
    };
  };

  # ---- System Monitor ---- #
  environment.systemPackages = [ pkgs.flakes.dux-gop ];

  # Keep full user PATH so dcal can detect blur and external helpers.
  systemd.user.services.dcal.path = lib.mkForce [ ];
}
