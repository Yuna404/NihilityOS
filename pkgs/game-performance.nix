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
  text = builtins.readFile ../scripts/playing.sh + builtins.readFile ../scripts/game-performance.sh;
}
