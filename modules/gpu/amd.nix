{ vars, ... }:

{
  # ---- AMD ---- #
  # overdrive allows overclocking, laptops keep the factory settings.
  hardware.amdgpu = {
    initrd.enable = true;
    opencl.enable = true;
    overdrive.enable = vars.profile == "desktop";
  };
}
