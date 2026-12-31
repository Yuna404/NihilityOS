{ lib, vars, ... }:

{
  imports = [
    ./dotfiles.nix
    ./shell.nix
    ./xdg.nix
    ./packages.nix
  ]
  ++ lib.optional (vars.dotfiles) ./theme.nix
  ++ lib.optionals (vars.shell != "none") [
    ./default-apps.nix
    ./search.nix
  ];

  # ---- User ---- #
  home = {
    inherit (vars) username stateVersion;
    homeDirectory = "/home/${vars.username}";
  };
}
