{
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Graphics Card ---- #
  services.lact.enable = true;

  # ---- RGB ---- #
  services.hardware.openrgb = lib.mkIf (vars.profile == "desktop") {
    enable = true;
    package = pkgs.openrgb-with-all-plugins;
    motherboard = vars.cpuVendor;
    server.port = 6742;
  };
}
