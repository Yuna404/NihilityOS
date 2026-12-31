{
  writeShellApplication,
  coreutils,
  gnugrep,
  gnused,
  jq,
  systemd,
  tries ? 3,
}:

writeShellApplication {
  name = "boot-rescue";
  runtimeInputs = [
    coreutils
    gnugrep
    gnused
    jq
    systemd
  ];
  runtimeEnv.TRIES = tries;
  text = builtins.readFile ../scripts/boot-rescue.sh;
}
