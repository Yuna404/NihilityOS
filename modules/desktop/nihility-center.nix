{ vars, ... }:

{
  # ---- Nihility Applications ---- #
  # Store, Center and Customisation come together.
  # It writes the apps it installs in nihility-center.json, never edit that file by hand.
  programs.nihility-center = {
    enable = true;
    user = vars.username;
    flake = "/home/${vars.username}/${vars.configDir}";
  };
}
