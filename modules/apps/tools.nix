{ pkgs, ... }:

{
  services.gnome.at-spi2-core.enable = true;

  # ---- Tools ---- #
  environment.systemPackages = with pkgs; [
    sbctl
    ddcutil
    jq

    # ---- Qt Theme And Images ---- #
    qtengine
    qt6.qtimageformats
    kdePackages.kimageformats

    # ---- Wallpaper Colors ---- #
    # The color filter of Wallhaven Carousel.
    python3
    imagemagick

    # ---- Spell Checking ---- #
    hunspellDicts.en_US
    hunspellDicts.fr-moderne
  ];

  # ---- Screen Recorder ---- #
  programs.gpu-screen-recorder = {
    enable = true;
    ui.enable = true;
  };
}
