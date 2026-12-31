{
  config,
  pkgs,
  ...
}:

{
  # ---- Shell Plugins ---- #
  # Runs until it worked once, then never again.
  systemd.user.services.dms-plugins = {
    description = "Restore the shell plugins on first login";
    wantedBy = [ "graphical-session.target" ];
    after = [
      "graphical-session.target"
      "dms.service"
    ];
    unitConfig.ConditionPathExists = "!%S/nihilityos/dms-plugins-restored";
    path = [ pkgs.git ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${config.programs.dank-material-shell.package}/bin/dms plugins restore %h/.config/dms/plugins.lock.json";
      # The shell started without the plugins folder, so tell it to look again.
      ExecStartPost = [
        "${pkgs.coreutils}/bin/touch %S/nihilityos/dms-plugins-restored"
        "-${config.programs.dank-material-shell.package}/bin/dms ipc call plugin-scan scan"
      ];
      StateDirectory = "nihilityos";
      Restart = "on-failure";
      RestartSec = "30s";
    };
  };
}
