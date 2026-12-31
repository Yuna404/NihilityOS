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
    # 48 kHz is what games, films and calls use. Music at 44.1 kHz or 96 kHz plays as it is, when nothing else plays.
    extraConfig.pipewire."92-sample-rates"."context.properties" = {
      "default.clock.rate" = 48000;
      "default.clock.allowed-rates" = [
        44100
        48000
        96000
      ];

      # The delay of the sound, in samples: 256 is 5 ms.
      "default.clock.quantum" = 256;
      "default.clock.min-quantum" = 128;
      "default.clock.max-quantum" = 1024;
    };
  };
}
