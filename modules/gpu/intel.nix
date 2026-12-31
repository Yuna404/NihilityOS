{ pkgs, ... }:

{
  # ---- Intel ---- #
  # Video decoding and compute.
  hardware.graphics = {
    extraPackages = with pkgs; [
      intel-media-driver
      intel-vaapi-driver
      intel-compute-runtime
      vpl-gpu-rt
    ];

    extraPackages32 = [ pkgs.driversi686Linux.intel-media-driver ];
  };
}
