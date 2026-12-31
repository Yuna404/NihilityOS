{ config, pkgs, ... }:

{
  # ---- Theme ---- #
  home.packages = with pkgs; [
    adw-gtk3
    darkly
    colloid-icon-theme
  ];

  # ---- Cursor ---- #
  home.pointerCursor = {
    enable = true;
    package = pkgs.phinger-cursors;
    name = "phinger-cursors-dark";
    size = 24;
    x11.enable = true;
  };

  # GTK apps read the cursor here.
  dconf.settings."org/gnome/desktop/interface" = {
    cursor-theme = config.home.pointerCursor.name;
    cursor-size = config.home.pointerCursor.size;
  };
}
