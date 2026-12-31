{
  lib,
  writeShellApplication,
  symlinkJoin,
  makeDesktopItem,
  runCommand,
  imagemagick,
  boot-splash,
  coreutils,
  gawk,
  gnugrep,
  gnused,
  jq,
  procps,
  qt6,
  systemd,
  util-linux,
}:

let
  # The pictures of the start of the computer.
  frames = "${boot-splash}/share/plymouth/themes/nihilityos";

  script = writeShellApplication {
    name = "good-night";
    runtimeInputs = [
      coreutils
      gawk
      gnugrep
      gnused
      jq
      procps
      qt6.qtdeclarative
      systemd
      util-linux
    ];
    runtimeEnv = {
      FRAMES = frames;
      WINDOW = "${../assets/good-night/window.qml}";
    };
    # Qt finds the plugins of the same version, not the ones of the session.
    text = ''
      export QT_PLUGIN_PATH=${lib.makeSearchPath qt6.qtbase.qtPluginPrefix [ qt6.qtbase ]}
      export QML_IMPORT_PATH=${qt6.qtdeclarative}/${qt6.qtbase.qtQmlPrefix}
      unset QT_QPA_PLATFORMTHEME QT_STYLE_OVERRIDE
    ''
    + builtins.readFile ../scripts/good-night.sh;
  };

  icon = runCommand "good-night-icon" { nativeBuildInputs = [ imagemagick ]; } ''
    mkdir -p $out/share/icons/hicolor/256x256/apps
    magick ${frames}/0.png -gravity center -crop 480x480+0+0 +repage -resize 256x256 \
      \( -size 256x256 xc:black -fill white -draw 'roundrectangle 0,0 255,255 56,56' \) \
      -alpha off -compose CopyOpacity -composite $out/share/icons/hicolor/256x256/apps/good-night.png
  '';

  entry = makeDesktopItem {
    name = "good-night";
    desktopName = "Good night";
    comment = "Turns the computer off when the downloads are over";
    exec = "good-night";
    icon = "good-night";
    categories = [
      "Game"
      "Utility"
    ];
    keywords = [
      "steam"
      "download"
      "shutdown"
      "sleep"
      "extinction"
      "veille"
      "nuit"
    ];
    extraConfig = {
      "Name[fr]" = "Bonne nuit";
      "Comment[fr]" = "Éteint le PC quand les téléchargements sont finis";
    };
  };
in
symlinkJoin {
  name = "good-night";
  paths = [
    script
    icon
    entry
  ];
  meta.mainProgram = "good-night";
}
