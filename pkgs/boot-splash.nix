{ runCommand, libwebp }:

# The pictures come from assets/boot/render.py.
runCommand "nihilityos-boot-splash" { nativeBuildInputs = [ libwebp ]; } ''
  theme=$out/share/plymouth/themes/nihilityos
  mkdir -p $theme
  for picture in ${../assets/boot/frames}/*.webp; do
    dwebp -quiet "$picture" -o "$theme/$(basename "$picture" .webp).png"
  done
  cp ${../assets/boot/nihilityos.script} $theme/nihilityos.script
  substitute ${../assets/boot/nihilityos.plymouth} $theme/nihilityos.plymouth --subst-var out
''
