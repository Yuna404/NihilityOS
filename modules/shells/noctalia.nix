{ pkgs, vars, ... }:

{
  # ---- Shell ---- #
  # Bar, launcher, notifications and settings.
  programs.noctalia = {
    enable = true;
    # A screen that turns off while the password is asked: without this, the window never comes back.
    package = pkgs.noctalia.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ../../pkgs/patches/noctalia-panel-closed.patch ];
    });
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

  # ---- Files ---- #
  # Luciole, by the authors of Noctalia. Also the window that opens and saves files in the other apps.
  xdg.portal.extraPortals = [ pkgs.luciole ];

  # ---- Login Screen ---- #
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings.keyboard = {
      layout = vars.keyboard;
      variant = vars.keyboardVariant;
    };
  };
}
