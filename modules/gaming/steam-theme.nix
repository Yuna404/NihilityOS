{ pkgs, ... }:

let
  theme = "%h/.local/share/Steam/millennium/themes/Material-Theme";
in
{
  # ---- Steam Theme ---- #
  # Removes the slow parts of the theme, again after each theme update.
  systemd.user.services.steam-theme-lite = {
    description = "Strip heavy selectors from the Steam Material theme";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 3";
      ExecStart = "${pkgs.steam-theme-lite}/bin/steam-theme-lite ${theme}";
    };
  };

  systemd.user.paths.steam-theme-lite = {
    description = "Watch the Steam Material theme for updates";
    wantedBy = [ "default.target" ];
    pathConfig.PathChanged = [
      "${theme}/metadata.json"
      "${theme}/libraryroot.custom.css"
    ];
  };
}
