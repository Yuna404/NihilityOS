{ pkgs, ... }:

{
  # ---- Fonts ---- #
  fonts = {
    packages = with pkgs; [
      inter
      geist-font
      jetbrains-mono
      maple-mono.NF
      nerd-fonts.jetbrains-mono
      nerd-fonts.geist-mono
      font-awesome

      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
    ];

    fontconfig.defaultFonts = {
      sansSerif = [
        "Inter"
        "Noto Sans CJK JP"
      ];
      serif = [ "Noto Serif CJK JP" ];
      monospace = [
        "JetBrains Mono"
        "Noto Sans Mono CJK JP"
      ];
    };
  };
}
