{ config, ... }:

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
}
