{
  writeShellApplication,
  coreutils,
  power-profiles-daemon,
  procps,
}:

writeShellApplication {
  name = "game-performance";
  runtimeInputs = [
    coreutils
    power-profiles-daemon
    procps
  ];
  text = builtins.readFile ../scripts/game-performance.sh;
}
