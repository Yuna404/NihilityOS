# ---- Variables ---- #
{
  username = "me";
  hostname = "NihilityOS";
  configDir = ".local/share/nihilityos";
  stateVersion = "27.05";

  # ---- Region ---- #
  timeZone = "Europe/Paris";
  locale = "fr_FR.UTF-8";
  keyboard = "fr";
  keyboardVariant = "";

  # ---- Desktop ---- #
  # The bar, the launcher and the login screen around Umbriel: "dms" or "noctalia".
  # To change it, use the switch of Nihility Customisation: it also brings the settings of the other one.
  # With "none", the whole desktop is chosen in Nihility Store.
  shell = "dms";

  # ---- Ready-Made Settings ---- #
  # The look and the shortcuts of NihilityOS. With false, every app keeps its own.
  dotfiles = true;

  # ---- Start Rescue ---- #
  # With true, a version of the system that does not reach the login screen three times is left aside, and the computer
  # starts another one by itself.
  bootRescue = false;

  # ---- Backups ---- #
  # A folder on another disk that also gets the backups, empty for none.
  backupCopy = "";

  # ---- Hardware ---- #
  cpuVendor = "amd";
  gpu = [ ];
  profile = "desktop";
  steamScale = "1";
}
