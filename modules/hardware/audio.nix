{ ... }:

{
  # ---- Audio ---- #
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    wireplumber.enable = true;

    alsa = {
      enable = true;
      support32Bit = true;
    };

    # ---- Quality ---- #
    # Everything plays at 96 kHz. A sound card limited to 48 kHz stays at 48 kHz.
    extraConfig.pipewire."92-hires-audio"."context.properties" = {
      "default.clock.rate" = 96000;
      "default.clock.allowed-rates" = [ 96000 ];
      "default.clock.quantum" = 512;
      "default.clock.min-quantum" = 256;
      "default.clock.max-quantum" = 2048;
    };
  };
}
