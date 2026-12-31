{
  writeShellApplication,
  coreutils,
  findutils,
  fzf,
  gitMinimal,
  gnugrep,
  gnused,
  gnutar,
  rsync,
  zstd,
  copyTo ? "",
}:

writeShellApplication {
  name = "config-backup";
  runtimeInputs = [
    coreutils
    findutils
    fzf
    gitMinimal
    gnugrep
    gnused
    gnutar
    rsync
    zstd
  ];
  # The folder of the second disk, empty for none.
  runtimeEnv.BACKUP_COPY = copyTo;
  text = builtins.readFile ../scripts/config-backup.sh;
}
