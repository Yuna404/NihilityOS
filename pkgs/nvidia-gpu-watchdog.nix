{
  writeShellApplication,
  coreutils,
  gawk,
  systemd,
  gpu-reset,
}:

writeShellApplication {
  name = "nvidia-gpu-watchdog";
  runtimeInputs = [
    coreutils
    gawk
    systemd
    gpu-reset
  ];
  text = builtins.readFile ../scripts/nvidia-gpu-watchdog.sh;
}
