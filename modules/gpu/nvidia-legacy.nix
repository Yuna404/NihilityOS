{ ... }:

{
  # ---- NVIDIA GTX 900 And GTX 10 ---- #
  # 580 is the last driver for these cards, and only the closed one works.
  hardware.nvidia = {
    open = false;
    branch = "legacy_580";
  };
}
