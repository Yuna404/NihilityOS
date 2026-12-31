{ makeBinaryWrapper, fromFlake }:

# UNDERTERM_BAND=0 draws the window in one piece, needed for a clean blur.
(fromFlake "underterm").default.overrideAttrs (old: {
  nativeBuildInputs = old.nativeBuildInputs ++ [ makeBinaryWrapper ];

  postFixup = (old.postFixup or "") + ''
    wrapProgram $out/bin/underterm --set-default UNDERTERM_BAND 0
  '';
})
