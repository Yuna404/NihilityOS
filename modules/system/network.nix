{ vars, ... }:

{
  # ---- Network ---- #
  networking = {
    hostName = vars.hostname;
    networkmanager.enable = true;
    nftables.enable = true;
  };

  # The desktop starts without waiting for the network.
  systemd.services.NetworkManager-wait-online.enable = false;

  # ---- Speed ---- #
  boot.kernel.sysctl = {
    "net.core.default_qdisc" = "fq";
    # Only the CachyOS kernel has version 3 of BBR.
    "net.ipv4.tcp_congestion_control" = "bbr3";
    "net.core.rmem_max" = 16777216;
    "net.core.wmem_max" = 16777216;
    "net.ipv4.tcp_mtu_probing" = 1;
  };
}
