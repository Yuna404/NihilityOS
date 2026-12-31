{ config, pkgs, ... }:

let
  gpu-reset = pkgs.gpu-reset.override { nvidia = config.hardware.nvidia.package; };
  watchdog = pkgs.nvidia-gpu-watchdog.override { inherit gpu-reset; };
in
{
  # ---- Crash Recovery ---- #
  # Restarts the NVIDIA driver after a crash instead of leaving a black screen.
  environment.systemPackages = [
    gpu-reset
    pkgs.psmisc
  ];

  systemd.services.nvidia-gpu-watchdog = {
    description = "Watch kernel logs for fatal NVIDIA GPU lockups and recover cleanly";
    unitConfig.ConditionPathExists = "/sys/module/nvidia";
    after = [ "multi-user.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${watchdog}/bin/nvidia-gpu-watchdog";
      Restart = "always";
      RestartSec = "5s";
    };
  };
}
