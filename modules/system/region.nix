{ vars, ... }:

{
  # ---- Region ---- #
  time.timeZone = vars.timeZone;
  i18n.defaultLocale = vars.locale;

  # ---- Keyboard ---- #
  services.xserver.xkb = {
    layout = vars.keyboard;
    variant = vars.keyboardVariant;
  };

  console.useXkbConfig = true;
}
