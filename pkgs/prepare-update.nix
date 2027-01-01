{
  writeShellApplication,
  coreutils,
  git,
  gnugrep,
  jq,
  networkmanager,
  nix,
  procps,
  systemd,
}:

writeShellApplication {
  name = "prepare-update";
  runtimeInputs = [
    coreutils
    git
    gnugrep
    jq
    networkmanager
    nix
    procps
    systemd
  ];
  text = builtins.readFile ../scripts/playing.sh + builtins.readFile ../scripts/prepare-update.sh;
}
