{
  inputs,
  vars,
  ...
}:

{
  # ---- Nix ---- #
  nixpkgs.config.allowUnfree = true;
  # The "man" pages stay. The web pages of the packages weigh 170 MB.
  documentation.nixos.enable = false;
  documentation.doc.enable = false;

  # ---- Overlays ---- #
  # Add packages to pkgs. Ours are in the pkgs/ folder.
  nixpkgs.overlays = [
    (import ../../pkgs inputs)
    inputs.nix-cachyos-kernel.overlays.pinned
  ];

  # ---- Cleanup ---- #
  programs.nh = {
    enable = true;
    flake = "/home/${vars.username}/${vars.configDir}";
    clean = {
      enable = true;
      # Never fewer than the number chosen in Nihility Center, which removes the others by itself.
      extraArgs = "--keep-since 7d --keep $(sed 's/all/999/' /var/lib/nihility-center/keep 2>/dev/null || echo 5)";
    };
  };

  # ---- Priority ---- #
  # The desktop stays smooth during a rebuild.
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "@wheel"
    ];

    # ---- Storage ---- #
    # Below 5 GB free, a build removes old packages until 15 GB are free.
    auto-optimise-store = true;
    min-free = 5368709120;
    max-free = 16106127360;
    download-buffer-size = 268435456;

    # ---- Binary Caches ---- #
    # Packages already built, downloaded instead of compiled. The first one is ours.
    substituters = [
      "https://nihilityos.cachix.org"
      "https://nix-community.cachix.org"
      "https://nix-cache.duxlabs.dev"
      "https://cache.lantian.pub/lantian"
      "https://noctalia.cachix.org"
    ];

    trusted-public-keys = [
      "nihilityos.cachix.org-1:MoM6f6Qd4t4KLwNmxzGFEhlBbEE1YUBBsBwIvbSftVY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };
}
