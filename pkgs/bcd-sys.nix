{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  attr,
  coreutils,
  gawk,
  gnugrep,
  gnused,
  hivex,
  pev,
  python3,
  util-linux,
  xxd,
}:

# Creates the Windows boot files from Linux, used by windows-boot.
stdenvNoCC.mkDerivation {
  pname = "bcd-sys";
  version = "0-unstable-2026-08-26";

  src = fetchFromGitHub {
    owner = "jpz4085";
    repo = "BCD-SYS";
    rev = "b87f498568b661f65af15f4f8a5273da4d6a4fe8";
    hash = "sha256-tdFxW2QnZJle6PvSWt5fI+jWY9BNbXenPbQb+ElMBb8=";
  };

  nativeBuildInputs = [ makeWrapper ];

  # The original script writes in its own folder, which is read-only on NixOS.
  postPatch = ''
    substituteInPlace Linux/{bcd-sys,recovery,winload}.sh \
      --replace-fail 'resdir="."' "resdir=\"$out/share/bcd-sys\""
    substituteInPlace Linux/bcd-sys.sh \
      --replace-fail 'tmpdir="."' 'tmpdir="''${TMPDIR:-/tmp}"' \
      --replace-fail 'missing+=" fatattr"' ':'
    substituteInPlace Linux/update_device.sh \
      --replace-fail 'grep $part ' 'grep -w $part '
    patchShebangs Linux
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 Linux/bcd-sys.sh $out/bin/bcd-sys
    install -Dm755 -t $out/share/bcd-sys Linux/{recovery,update_device,wbmfwvar,winload}.sh
    cp -r Resources Templates $out/share/bcd-sys
    chmod -R u+w $out/share/bcd-sys

    wrapProgram $out/bin/bcd-sys --set LC_ALL C --prefix PATH : ${
      lib.makeBinPath [
        attr
        coreutils
        gawk
        gnugrep
        gnused
        hivex
        pev
        python3
        util-linux
        xxd
      ]
    }

    runHook postInstall
  '';

  meta = {
    description = "Set up the Windows BCD store and boot files from Linux";
    homepage = "https://github.com/jpz4085/BCD-SYS";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "bcd-sys";
  };
}
