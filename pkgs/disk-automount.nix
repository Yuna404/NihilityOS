{
  writeShellApplication,
  coreutils,
  gawk,
  gnused,
  jq,
  ntfs3g,
  systemd,
  util-linux,
}:

writeShellApplication {
  name = "disk-automount";
  runtimeInputs = [
    coreutils
    gawk
    gnused
    jq
    ntfs3g
    systemd
    util-linux
  ];
  text = builtins.readFile ../scripts/disk-automount.sh;
}
