{
  folder,
  inputs,
  lib,
  vars,
  ...
}:

{
  # ---- Home Manager ---- #
  # Manages the user files and apps, everything is in home/.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    extraSpecialArgs = { inherit folder inputs vars; };
    sharedModules = lib.optional (vars.shell != "none") inputs.dux-search.homeModules.dsearch;
    users.${vars.username} = import ../../home;
  };
}
