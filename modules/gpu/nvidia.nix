{ config, lib, ... }:

let
  hybrid = config.hardware.nvidia.prime.offload.enable;
  profile = "Limit Free Buffer Pool On Wayland Compositors";
in
{
  imports = [ ../services/gpu-watchdog.nix ];

  # ---- Driver ---- #
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    open = lib.mkDefault true;
    nvidiaSettings = false;
  };

  # Loads the driver early, except on hybrid laptops where the other GPU draws the screen.
  boot.initrd.kernelModules = lib.mkIf (!hybrid) [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];

  # ---- Environment ---- #
  # Video decoding on the GPU, and 12 GB of shader cache for games.
  environment.variables = {
    NVD_BACKEND = "direct";
    __GL_SHADER_DISK_CACHE_SIZE = "12884901888";
  }
  // lib.optionalAttrs (!hybrid) { LIBVA_DRIVER_NAME = "nvidia"; };

  # ---- Compositor VRAM ---- #
  # Without this, the desktop keeps video memory it no longer uses.
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
    builtins.toJSON {
      rules =
        map
          (matches: {
            pattern = {
              feature = "procname";
              inherit matches;
            };
            inherit profile;
          })
          [
            "niri"
            "umbriel"
            ".umbriel-wrapped"
            ".dms-wrapped"
          ];

      profiles = [
        {
          name = profile;
          settings = [
            {
              key = "GLVidHeapReuseRatio";
              value = 0;
            }
          ];
        }
      ];
    };
}
