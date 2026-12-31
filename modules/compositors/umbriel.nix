{ vars, ... }:
{
  # ---- Umbriel ---- #
  programs.umbriel.enable = true;
  services.displayManager.defaultSession = "umbriel";

  # Umbriel asks for this priority to stay smooth when the processor is busy.
  systemd.services."user@".serviceConfig.LimitRTPRIO = 1;

  # ---- Portals ---- #
  # Choose which program opens files and shares the screen.
  xdg.portal.config.umbriel = {
    default = [
      "umbriel"
      "gtk"
    ];
    "org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];
  };

  # ---- Dotfiles ---- #
  # The complete settings, or a short file to build your own.
  home-manager.users.${vars.username}.dotfiles =
    if vars.dotfiles then
      {
        "umbriel/config.toml" = "umbriel/config.toml";
        "umbriel/modules" = "umbriel/modules";
        "umbriel/shell.toml" = "umbriel/shells/${vars.shell}.toml";
      }
    else
      {
        "umbriel/config.toml" = "umbriel-starter/config.toml";
        "umbriel/apps.toml" = "umbriel-starter/apps.toml";
        "umbriel/shell.toml" = "umbriel-starter/shells/${vars.shell}.toml";
      };
}
