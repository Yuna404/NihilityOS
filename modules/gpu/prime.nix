{ config, vars, ... }:

{
  # ---- Hybrid Graphics ---- #
  # The NVIDIA GPU sleeps until a program is started with nvidia-offload.
  hardware.nvidia = {
    powerManagement.finegrained = config.hardware.nvidia.open;

    prime = vars.prime // {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
    };
  };
}
