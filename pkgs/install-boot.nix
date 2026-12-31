{
  lib,
  runCommandLocal,
  writeShellApplication,
  writeShellScript,
  coreutils,
  gnugrep,
  installer,
  limit,
}:

let
  # The version in use is not counted, it always stays: with 1, the menu has the new version and the one to go back to.
  limits = [
    limit
  ]
  ++ lib.filter (fewer: fewer < limit) [
    5
    3
    2
    1
  ];

  # NixOS writes the limit inside its installer: one copy for each limit.
  installers = runCommandLocal "boot-installers" { } ''
    builder=$(grep -om 1 '/nix/store/[^ ]*/bin/systemd-boot' ${installer})
    line='^CONFIGURATION_LIMIT = int("[0-9]*")$'
    newest='^    return configurations\[-configurationLimit:\]$'
    [ "$(grep -c "$line" "$builder")" = 1 ]
    [ "$(grep -c "$newest" "$builder")" = 1 ]
    keep='    booted = os.path.realpath("\/run\/booted-system")\n'
    keep+='    older = [c for c in configurations[:-configurationLimit] if os.path.realpath(system_dir(*c)) == booted]\n'
    keep+='    return older + configurations[-configurationLimit:]'
    mkdir -p $out/builders
    for limit in ${toString limits}; do
      sed "s/$line/CONFIGURATION_LIMIT = int(\"$limit\")/; s/$newest/$keep/" "$builder" > $out/builders/$limit
      sed "s|$builder|$out/builders/$limit|" ${installer} > $out/$limit
      chmod +x $out/$limit $out/builders/$limit
    done
  '';

  script = writeShellApplication {
    name = "install-boot";
    runtimeInputs = [
      coreutils
      gnugrep
    ];
    runtimeEnv.LIMITS = toString limits;
    text = builtins.readFile ../scripts/install-boot.sh;
  };
in
writeShellScript "install-boot" ''exec ${lib.getExe script} ${installers} "$@"''
