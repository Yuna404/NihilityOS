{
  writeShellApplication,
  coreutils,
  git,
  gnugrep,
  gnused,
  configDir ? ".local/share/nihilityos",
}:

writeShellApplication {
  name = "nihilityos-shell";
  runtimeInputs = [
    coreutils
    git
    gnugrep
    gnused
  ];
  runtimeEnv = {
    SETTINGS = "${../config}";
    CONFIG_DIR = configDir;
  };
  text = builtins.readFile ../scripts/nihilityos-shell.sh;
}
