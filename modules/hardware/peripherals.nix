{ ... }:

{
  # ---- Devices ---- #
  # i2c changes the monitor brightness, uinput creates virtual controllers.
  hardware = {
    i2c.enable = true;
    uinput.enable = true;
  };

  # ---- Services ---- #
  services = {
    upower.enable = true;
    colord.enable = true;
    power-profiles-daemon.enable = true;
  };
}
