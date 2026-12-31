{ config, ... }:

{
  # ---- Distribution Name ---- #
  # Only the name changes, the id stays "nixos" because many programs look for it.
  system.nixos.distroName = "NihilityOS";

  # ---- Distribution Logo ---- #
  # DMS always draws the NixOS logo for this id, so its settings use the file in /etc.
  system.nixos.extraOSReleaseArgs.LOGO = "nihility-center";
  environment.etc."nihility-logo.svg".source =
    "${config.programs.nihility-center.package}/share/icons/hicolor/symbolic/apps/nihility-symbolic.svg";
}
