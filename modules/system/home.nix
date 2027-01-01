{
  folder,
  inputs,
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Home Manager ---- #
  # Manages the user files and apps, everything is in home/.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # A file in the way of a link is kept as <name>.hm-bak. The backups that were there get a number: none is lost,
    # and none stops an update.
    backupCommand = pkgs.writeShellScript "keep-old-file" ''
      if ${pkgs.diffutils}/bin/cmp -s "$1" "$1.hm-bak"; then
        mv -T "$1" "$1.hm-bak"
      else
        mv -T --backup=numbered "$1" "$1.hm-bak"
      fi
    '';
    extraSpecialArgs = { inherit folder inputs vars; };
    sharedModules = lib.optional (vars.shell == "dms") inputs.dux-search.homeModules.dsearch;
    users.${vars.username} = import ../../home;
  };

  # ---- At Startup ---- #
  # Its settings step opened the network folders for nothing, and they crashed when it closed.
  systemd.services."home-manager-${vars.username}".environment.GIO_USE_VFS = "local";
}
