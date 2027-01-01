{
  lib,
  writeShellApplication,
  runCommand,
  btrfs-progs,
  coreutils,
  curl,
  dosfstools,
  e2fsprogs,
  efibootmgr,
  gawk,
  git,
  gnugrep,
  gnused,
  gptfdisk,
  jq,
  nix,
  nixos-install-tools,
  ntfs3g,
  parted,
  pciutils,
  systemd,
  util-linux,
  stateVersion,
}:

let
  # What the installed computer gets: the template, and the settings that belong to the person.
  template = runCommand "nihilityos-template" { } ''
    cp -r ${lib.cleanSource ../../template} $out
    chmod -R u+w $out
    cp -r ${../../config} $out/config
  '';
in
writeShellApplication {
  name = "nihility-install";
  runtimeInputs = [
    btrfs-progs
    coreutils
    curl
    dosfstools
    e2fsprogs
    efibootmgr
    gawk
    git
    gnugrep
    gnused
    gptfdisk
    jq
    nix
    nixos-install-tools
    ntfs3g
    parted
    pciutils
    systemd
    util-linux
  ];
  runtimeEnv = {
    NIHILITY_TEMPLATE = "${template}";
    NIHILITY_STATE_VERSION = stateVersion;
  };
  text = builtins.readFile ../scripts/nihility-install.sh;
  passthru = { inherit template; };
}
