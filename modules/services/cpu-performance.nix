{ config, pkgs, ... }:

{
  # ---- CPU Performance ---- #
  systemd.services.cpu-performance = {
    description = "Set the performance power profile";
    after = [ "power-profiles-daemon.service" ];
    requires = [ "power-profiles-daemon.service" ];
    wantedBy = [ "graphical.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "-${config.services.power-profiles-daemon.package}/bin/powerprofilesctl set performance";
    };
  };

  # ---- Only While Playing ---- #
  # Does nothing without the choice of Nihility Gaming, which is a file of the person.
  systemd.user.services.game-performance = {
    description = "Performance power profile only while a game runs";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.game-performance}/bin/game-performance";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  systemd.user.paths.game-performance = {
    description = "Follow the performance choice of Nihility Gaming";
    wantedBy = [ "default.target" ];
    pathConfig.PathChanged = "%E/nihilityos/performance";
  };
}
