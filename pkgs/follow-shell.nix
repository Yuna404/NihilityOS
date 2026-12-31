{
  writeShellApplication,
  coreutils,
  gnugrep,
  gnused,
}:

writeShellApplication {
  name = "follow-shell";
  runtimeInputs = [
    coreutils
    gnugrep
    gnused
  ];
  text = builtins.readFile ../scripts/follow-shell.sh;
}
