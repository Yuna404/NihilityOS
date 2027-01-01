{ lib, vars, ... }:

{
  imports = [
    ./dotfiles.nix
    ./shell.nix
    ./xdg.nix
    ./packages.nix
  ]
  ++ lib.optional (vars.dotfiles) ./theme.nix
  ++ lib.optional (vars.shell != "none") ./default-apps.nix
  # Only DMS uses it.
  ++ lib.optional (vars.shell == "dms") ./search.nix;

  # ---- User ---- #
  home = {
    inherit (vars) username stateVersion;
    homeDirectory = "/home/${vars.username}";
  };
}
