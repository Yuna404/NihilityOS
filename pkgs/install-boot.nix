{
  lib,
  runCommandLocal,
  writeShellApplication,
  writeShellScript,
  coreutils,
  gnugrep,
  installer,
  limit,
  esp,
}:

let
  # The version in use and the chosen one always stay: with 0, the menu has nothing else.
  limits = [
    limit
  ]
  ++ lib.filter (fewer: fewer < limit) [
    5
    3
    2
    1
    0
  ];

  # NixOS writes the limit inside its installer: one copy for each limit.
  installers = runCommandLocal "boot-installers" { } ''
    builder=$(grep -om 1 '/nix/store/[^ ]*/bin/systemd-boot' ${installer})
    line='^CONFIGURATION_LIMIT = int("[0-9]*")$'
    newest='^    return configurations\[-configurationLimit:\]$'
    [ "$(grep -c "$line" "$builder")" = 1 ]
    [ "$(grep -c "$newest" "$builder")" = 1 ]
    keep='    stay = [os.path.realpath(p) for p in ("\/run\/booted-system", sys.argv[-1])]\n'
    keep+='    return [c for place, c in enumerate(configurations, configurationLimit - len(configurations))\n'
    keep+='            if place >= 0 or os.path.realpath(system_dir(*c)) in stay]'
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
    runtimeEnv = {
      LIMITS = toString limits;
      ESP = esp;
    };
    text = builtins.readFile ../scripts/install-boot.sh;
  };
in
writeShellScript "install-boot" ''exec ${lib.getExe script} ${installers} "$@"''
