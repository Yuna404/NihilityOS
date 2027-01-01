{
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Updates In Advance ---- #
  # The next version waits on the disk, so the update only has to install it.
  # Does nothing without the choice of Nihility Center, which is a file of the person.
  systemd.user.services.prepare-update = {
    description = "Download the next version of NihilityOS in advance";
    unitConfig.ConditionUser = vars.username;
    # An installation must not wait for it.
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      ExecStart = ''${lib.getExe pkgs.prepare-update} "%h/${vars.configDir}" ${vars.hostname}'';
      Nice = 19;
      IOSchedulingClass = "idle";
    };
  };

  systemd.user.timers.prepare-update = {
    description = "Look for the next version of NihilityOS";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnStartupSec = "15min";
      OnCalendar = "0/3:00";
      RandomizedDelaySec = "30min";
    };
  };

  systemd.user.paths.prepare-update = {
    description = "Follow the choice of Nihility Center for the updates";
    wantedBy = [ "default.target" ];
    pathConfig.PathChanged = "%E/nihilityos/updates";
  };
}
