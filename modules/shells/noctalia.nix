{ pkgs, vars, ... }:

{
  # ---- Shell ---- #
  # Bar, launcher, notifications and settings.
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    recommendedServices.enable = true;
  };

  # Read before the settings of the person, who can change everything.
  # Without the first line, the open apps close when the shell restarts.
  environment.etc."xdg/noctalia/nihilityos.toml".source =
    (pkgs.formats.toml { }).generate "nihilityos.toml"
      {
        shell = {
          launch_apps_as_systemd_services = true;
          polkit_agent = true;
        };
      };

  # ---- Login Screen ---- #
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings.keyboard = {
      layout = vars.keyboard;
      variant = vars.keyboardVariant;
    };
  };
}
