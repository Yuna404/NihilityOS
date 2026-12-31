{
  inputs,
  pkgs,
  vars,
  ...
}:

{
  imports = [ inputs.nix-cachyos-kernel.nixosModules.epic-eac ];

  # ---- Steam ---- #
  # Millennium adds themes to Steam. The interface scale is in vars.nix.
  programs.steam = {
    enable = true;
    package = pkgs.steamWithMillennium.override {
      extraEnv.SDL_VIDEO_X11_SCALING_FACTOR = vars.steamScale;
    };
  };

  # ---- Anti-Cheat ---- #
  # Lets Epic install its anti-cheat for the games that need it.
  services.epic-eac.enable = true;
}
