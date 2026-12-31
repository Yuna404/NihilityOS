{
  lib,
  writeShellApplication,
  bcd-sys,
  coreutils,
  diffutils,
  efibootmgr,
  gnugrep,
  gnused,
  hivex,
  util-linux,
}:

writeShellApplication {
  name = "windows-boot";
  runtimeInputs = [
    bcd-sys
    coreutils
    diffutils
    gnugrep
    gnused
    hivex
    util-linux
  ];
  runtimeEnv.EFIBOOTMGR = lib.getExe efibootmgr;
  text = builtins.readFile ../scripts/windows-boot.sh;
}
