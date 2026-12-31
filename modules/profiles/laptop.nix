{ vars, ... }:

{
  # ---- Battery ---- #
  networking.networkmanager.wifi.powersave = true;

  # ---- Cooling ---- #
  services.thermald.enable = vars.cpuVendor == "intel";

  # ---- Lid ---- #
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };
}
