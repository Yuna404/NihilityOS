{ lib, vars, ... }:

{
  xdg = {
    enable = true;

    # ---- Folders ---- #
    userDirs = {
      enable = true;
      createDirectories = true;
    };
  };

  # ---- Terminal ---- #
  home.sessionVariables = lib.mkIf (vars.shell != "none") { TERMINAL = "underterm"; };
}
