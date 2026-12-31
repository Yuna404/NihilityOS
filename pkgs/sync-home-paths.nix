{
  writeShellApplication,
  coreutils,
  gnused,
}:

writeShellApplication {
  name = "sync-home-paths";
  runtimeInputs = [
    coreutils
    gnused
  ];
  text = builtins.readFile ../scripts/sync-home-paths.sh;
}
