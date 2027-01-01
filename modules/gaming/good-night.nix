{ pkgs, ... }:

{
  # ---- Good Night ---- #
  # An app of the launcher: waits for the end of the Steam downloads, then turns the computer off.
  # Does nothing until someone opens it.
  environment.systemPackages = [ pkgs.good-night ];
}
