{
  description = "NihilityOS, a NixOS made for games, and its installer";

  # The versions of every computer. "nix flake update", try them, then push: the others get exactly these.
  # "follows" makes a source use our nixpkgs instead of downloading its own.
  inputs = {
    # ---- Core ---- #
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/master";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nihility Store, Center, Customisation and Gaming. The name stays: installed computers use it.
    nihility-center = {
      url = "github:Yuna404/NihilityCenter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- Desktop ---- #
    # This branch only moves once the package is in its cache: nothing to compile.
    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    # ---- Dux Ecosystem ---- #
    dux-shell = {
      url = "github:duxlabs-dev/dux-shell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-greeter = {
      url = "github:duxlabs-dev/dux-greeter/stable-2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-files = {
      url = "github:duxlabs-dev/dux-files/stable-2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-search = {
      url = "github:duxlabs-dev/dux-search/stable-2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-calendar = {
      url = "github:duxlabs-dev/dux-calendar/stable-2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-edit = {
      url = "github:duxlabs-dev/dux-edit/stable-2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-gop = {
      url = "github:duxlabs-dev/dux-gop/stable-2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dux-plugin-registry = {
      url = "github:duxlabs-dev/dux-plugin-registry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ---- Apps ---- #
    flatpak.url = "github:gmodena/nix-flatpak";

    ardia = {
      url = "github:ardia-browser/ardia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    underterm = {
      url = "github:tarilka0gg/underterm";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      # What template/flake.nix calls: the system of one computer, from its own files.
      lib.computer = import ./modules/computer.nix inputs;

      # What scripts/fill-cache.sh builds once for everybody.
      lib.cache = import ./modules/cache.nix inputs;

      packages.${system} = rec {
        # The part that works on the computer.
        nihility-install = pkgs.callPackage ./installer/nix/install.nix {
          stateVersion = nixpkgs.lib.trivial.release;
        };
        # The window. Outside of the live USB drive it is a demo.
        installer = pkgs.callPackage ./installer/nix/package.nix { inherit nihility-install; };
        default = installer;
        # The image to write on a USB drive.
        iso = self.nixosConfigurations.live.config.system.build.isoImage;
      };

      nixosConfigurations.live = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit self; };
        modules = [ ./installer/nix/live.nix ];
      };
    };
}
