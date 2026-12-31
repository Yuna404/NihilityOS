# What our binary cache holds: the free packages of a computer, for each shell. scripts/fill-cache.sh reads it.
{ self, nixpkgs, ... }@inputs:

let
  inherit (nixpkgs) lib;
  pkgs = nixpkgs.legacyPackages.x86_64-linux;

  # The folder that the installer would write.
  folder =
    shell:
    pkgs.runCommand "computer-${shell}" { } ''
      cp -r ${../template} $out
      chmod -R u+w $out
      cp -r ${../config} $out/config
      sed -i 's/^  shell = .*/  shell = "${shell}";/' $out/vars.nix
      ${lib.optionalString (shell == "none") "sed -i 's/^  dotfiles = .*/  dotfiles = false;/' $out/vars.nix"}
    '';

  packages =
    shell:
    let
      computer = self.lib.computer {
        inputs = inputs // { inherit self; };
        folder = folder shell;
      };
      inherit (computer.NihilityOS) config;
      user = config.users.users.me;
    in
    config.environment.systemPackages
    ++ config.fonts.packages
    ++ config.systemd.packages
    ++ user.packages
    ++ config.home-manager.users.me.home.packages
    ++ lib.concatMap (service: service.path) (lib.attrValues config.systemd.services)
    ++ lib.optional (shell == "dms") config.programs.dms-greeter.package
    ++ [
      config.systemd.package
      config.boot.plymouth.package
      config.i18n.glibcLocales
    ];

  # Not NVIDIA, Steam and the like: their licences do not let us share them. Not what takes a second to build either.
  shared =
    package:
    lib.isDerivation package
    && !(package.meta.unfree or false)
    && !(package.preferLocalBuild or false)
    && !lib.hasPrefix "steam" package.name;
in
map (package: {
  inherit (package) name;
  drv = package.drvPath;
  out = package.outPath;
}) (lib.unique (lib.filter shared (lib.concatMap packages [ "dms" "noctalia" "none" ])))
