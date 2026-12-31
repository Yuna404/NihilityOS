{
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Base Apps ---- #
  # The rest of the configuration needs these, so they are not in Nihility Center.
  home.packages =
    with pkgs;
    [ fastfetch ]
    # Without a shell, the terminal and the launcher come from Nihility Center.
    ++ lib.optionals (vars.shell != "none") [
      flakes.underterm
      zed-editor
      nvtop

      # ---- Files ---- #
      loupe
      ffmpeg
      p7zip-rar

      # ---- Nix Tools ---- #
      nixd
      nixfmt
      ripgrep
    ];
}
