# Builds one computer from its own folder. Nothing of that folder is ever written here.
sources:
{ inputs, folder }:

let
  inherit (sources.nixpkgs) lib;

  # A choice that is newer than someone's vars.nix takes its value from the template.
  defaults = removeAttrs (import ../template/vars.nix) [ "username" "hostname" "configDir" "stateVersion" ];
  vars = defaults // import (folder + "/vars.nix");

  # The installer only copies the settings that the chosen profile and shell use.
  look = if vars.dotfiles then "umbriel" else "umbriel-starter";
  missing =
    if vars.shell == "none" then
      vars.dotfiles
    else
      !builtins.pathExists (folder + "/config/${look}/shells/${vars.shell}.toml");
in
{
  ${vars.hostname} = lib.nixosSystem {
    # Every module can read these. "inputs" also has what the person added in their flake.nix.
    specialArgs = {
      inputs = inputs // sources // { inherit (inputs) self; };
      vars = lib.throwIf missing "vars.nix: \"shell\" or \"dotfiles\" was changed, but the config folder does not have their files. Put the old value back. To change the shell, use the switch of Nihility Customisation, or the command nihilityos-shell." vars;
      inherit folder;
    };
    modules = [
      ./default.nix

      # ---- This Computer ---- #
      (folder + "/hardware-configuration.nix")
      (folder + "/user.nix")
      (sources.nihility-center.lib.fromList (folder + "/nihility-center.json"))

      # ---- Core ---- #
      sources.home-manager.nixosModules.home-manager
      sources.flatpak.nixosModules.nix-flatpak
      sources.nihility-center.nixosModules.default
    ]
    # ---- Umbriel And Its Shell ---- #
    ++ lib.optionals (vars.shell != "none") [
      sources.umbriel.nixosModules.default
      sources.dux-edit.nixosModules.dux-edit
    ]
    ++ lib.optionals (vars.shell == "dms") [
      sources.dux-shell.nixosModules.dank-material-shell
      sources.dux-files.nixosModules.dux-files
      sources.dux-greeter.nixosModules.default
      sources.dux-calendar.nixosModules.dank-calendar
      sources.dux-plugin-registry.nixosModules.default
    ];
  };
}
