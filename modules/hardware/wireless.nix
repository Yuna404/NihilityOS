{ lib, ... }:

{
  # ---- Bluetooth ---- #
  hardware.bluetooth.enable = true;

  # ---- Wi-Fi ---- #
  # NetworkManager always turns it on, mkForce has the last word.
  networking.wireless.enable = lib.mkForce true;
}
