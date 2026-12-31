{
  config,
  folder,
  lib,
  pkgs,
  vars,
  ...
}:

let
  home = config.home.homeDirectory;

  # ---- Settings Of NihilityOS ---- #
  # What is linked from config/ to ~/.config/. Umbriel has its own in modules/compositors.
  ready = {
    dms = [
      "dms"
      "dankcal"
      "dfiles"
      "dsearch"
      "matugen"
    ];
    noctalia = [
      "noctalia"
      "matugen"
    ];
  }.${vars.shell}
  ++ [
    "dux"
    "fastfetch"
    "underterm/config"
    "ardia/config.json"
    "ardia/plugins/matugen-toolbar"
  ];
in
{
  # ---- Option ---- #
  # dotfiles."name" = "folder" links config/folder to ~/.config/name.
  options.dotfiles = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
  };

  config = {
    # The game settings are for everyone.
    dotfiles = lib.genAttrs ([ "proton" ] ++ lib.optionals vars.dotfiles ready) (path: path);

    # ---- Links ---- #
    # They point to the folder of the person, so an edit works without a rebuild. A setting that is newer than the
    # installation is not in that folder: it gets no link, the app keeps its own.
    home.file = lib.mapAttrs' (name: path: {
      name = ".config/${name}";
      value.source = config.lib.file.mkOutOfStoreSymlink "${home}/${vars.configDir}/config/${path}";
    }) (lib.filterAttrs (_: path: builtins.pathExists (folder + "/config/${path}")) config.dotfiles);

    # ---- Portability ---- #
    # Some apps need full paths, this writes the right user name in them.
    home.activation.syncHomePaths = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      HOME_DIR="${home}" \
      USER_NAME="${vars.username}" \
      CONFIG_DIR="${vars.configDir}" \
      ${pkgs.sync-home-paths}/bin/sync-home-paths
    '';

    # ---- Qt Theme ---- #
    # DMS writes this file again when the icons change, which replaces a link. So it is a copy, made once.
    home.activation.qtTheme = lib.mkIf vars.dotfiles (
      lib.hm.dag.entryAfter [ "syncHomePaths" ] ''
        from="${home}/${vars.configDir}/config/qtengine/${vars.shell}.json"
        to="${home}/.config/qtengine/config.json"
        if [ -f "$from" ] && [ ! -e "$to" ]; then
          run install -Dm644 "$from" "$to"
        fi
      ''
    );
  };
}
