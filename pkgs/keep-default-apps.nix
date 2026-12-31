{ writeShellApplication, coreutils }:

writeShellApplication {
  name = "keep-default-apps";
  runtimeInputs = [ coreutils ];
  text = builtins.readFile ../scripts/keep-default-apps.sh;
}
