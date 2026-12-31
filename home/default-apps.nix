{
  lib,
  pkgs,
  vars,
  ...
}:

let
  keep = "${pkgs.keep-default-apps}/bin/keep-default-apps";
in
{
  # ---- Default Apps ---- #
  # Change them in the settings of the shell, they are saved in config/mimeapps.list.
  dotfiles."mimeapps.list" = "mimeapps.list";

  # ---- Saving ---- #
  # Some apps replace the link with their own file, this puts it back in the configuration.
  # The folder is watched because a replaced link is not always seen.
  systemd.user.services.keep-default-apps = {
    Unit = {
      Description = "Save the default apps in the configuration";
      StartLimitIntervalSec = 0;
    };
    Service = {
      Type = "oneshot";
      Environment = "CONFIG_DIR=${vars.configDir}";
      ExecStart = keep;
    };
  };

  systemd.user.paths.keep-default-apps = {
    Unit.Description = "Watch the default apps";
    Path.PathChanged = "%h/.config";
    Install.WantedBy = [ "default.target" ];
  };

  home.activation.keepDefaultApps = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    CONFIG_DIR="${vars.configDir}" ${keep}
  '';

  # ---- After A Change Of Shell ---- #
  # Its file manager and its Qt theme.
  home.activation.followShell = lib.hm.dag.entryBetween [ "checkLinkTargets" ] [ "keepDefaultApps" ] ''
    CONFIG_DIR="${vars.configDir}" SHELL_NAME="${vars.shell}" ${pkgs.follow-shell}/bin/follow-shell
  '';
}
