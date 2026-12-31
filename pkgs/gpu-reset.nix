{
  writeShellApplication,
  coreutils,
  gawk,
  gnugrep,
  kbd,
  kmod,
  procps,
  psmisc,
  systemd,
  util-linux,
  linuxPackages,
  nvidia ? linuxPackages.nvidia_x11,
}:

# The desktop has to close first: the driver cannot be reloaded while it is in use.
writeShellApplication {
  name = "gpu-reset";
  runtimeInputs = [
    coreutils
    gawk
    gnugrep
    kbd
    kmod
    procps
    psmisc
    systemd
    util-linux
    nvidia.bin
  ];
  text = builtins.readFile ../scripts/gpu-reset.sh;
}
