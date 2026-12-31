{
  description = "My NihilityOS";

  inputs = {
    # The system itself. An update only moves this line's version, in flake.lock.
    nihilityos.url = "github:Yuna404/NihilityOS";

    # Nihility Center looks for these two here.
    nixpkgs.follows = "nihilityos/nixpkgs";
    home-manager.follows = "nihilityos/home-manager";
  };

  # Everything in this folder is yours, an update never touches it:
  # vars.nix (choices), user.nix (your own Nix), config/ (settings), nihility-center.json (written by Nihility Center).
  outputs =
    { nihilityos, ... }@inputs:
    {
      nixosConfigurations = nihilityos.lib.computer {
        inherit inputs;
        folder = ./.;
      };
    };
}
