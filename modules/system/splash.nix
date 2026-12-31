{ pkgs, ... }:

{
  # ---- Boot Animation ---- #
  # A black hole between the start menu and the login screen. Escape shows the text.
  boot.plymouth = {
    enable = true;
    theme = "nihilityos";
    themePackages = [ pkgs.boot-splash ];
    # Shows it before the graphics driver is ready, in real pixels on 4K screens.
    extraConfig = ''
      UseSimpledrm=1
      DeviceScale=1
    '';
  };

  # ---- Silent Boot ---- #
  # Only hides the text: everything is still in "journalctl -b".
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "udev.log_level=3"
  ];
}
