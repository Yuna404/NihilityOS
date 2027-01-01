{
  lib,
  stdenv,
  cmake,
  ninja,
  qt6,
  curl,
  qrencode,
  xkeyboard_config,
  nihility-install,
}:

stdenv.mkDerivation {
  pname = "nihility-installer";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../CMakeLists.txt
      ../src
      ../qml
      ../data
    ];
  };

  nativeBuildInputs = [
    cmake
    ninja
    qt6.wrapQtAppsHook
  ];
  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtsvg
    qt6.qtwayland
  ];

  qtWrapperArgs = [
    "--set-default NIHILITY_INSTALL ${lib.getExe nihility-install}"
    "--set-default NIHILITY_XKB ${xkeyboard_config}/share/X11/xkb"
    "--suffix PATH : ${lib.makeBinPath [
      curl
      qrencode
    ]}"
  ];

  meta = {
    description = "Installs NihilityOS from a window";
    mainProgram = "nihility-installer";
    platforms = [ "x86_64-linux" ];
  };
}
