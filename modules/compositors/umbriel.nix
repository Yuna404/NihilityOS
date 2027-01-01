{ pkgs, vars, ... }:

{
  # ---- Umbriel ---- #
  programs.umbriel.enable = true;
  services.displayManager.defaultSession = "umbriel";

  # Umbriel asks the system for the keyboard each time its colors change. When the answer is late, it uses this
  # keyboard instead of a QWERTY one.
  systemd.user.services.umbriel.environment = {
    XKB_DEFAULT_LAYOUT = vars.keyboard;
    XKB_DEFAULT_VARIANT = vars.keyboardVariant;
  };

  # Umbriel asks for this priority to stay smooth when the processor is busy.
  systemd.services."user@".serviceConfig.LimitRTPRIO = 1;

  # ---- Portals ---- #
  # Choose which program opens files and shares the screen.
  xdg.portal.config.umbriel = {
    default = [
      "umbriel"
      "gtk"
    ];
    "org.freedesktop.impl.portal.FileChooser" =
      {
        dms = [ "dfiles" ];
        noctalia = [
          "luciole"
          "gtk"
        ];
      }
      .${vars.shell};
  };

  # ---- Shell Switch ---- #
  # Brings the settings of the other shell and changes vars.nix. Used by Nihility Customisation, or in a terminal.
  environment.systemPackages = [ (pkgs.nihilityos-shell.override { inherit (vars) configDir; }) ];
  # Going back to this version of the system brings its shell back.
  environment.etc."nihilityos/shell".text = vars.shell;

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
