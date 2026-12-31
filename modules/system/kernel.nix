{
  config,
  inputs,
  vars,
  ...
}:

{
  imports = [ inputs.nix-cachyos-kernel.nixosModules.cachyos-eac ];

  # ---- Kernel ---- #
  # CachyOS kernel, tuned for speed and signed so that anti-cheat games accept it.
  cachyos-eac.enable = true;

  # ---- Scheduler ---- #
  # Shares the processor between apps, so the desktop and games stay smooth.
  # A laptop follows its power mode.
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      default_mode = if vars.profile == "desktop" then "Gaming" else "Auto";
    };
  };

  systemd.services.scx_loader.restartTriggers = [
    config.environment.etc."scx_loader.toml".source
  ];

  # ---- Windows Games ---- #
  # Lets Wine and Proton synchronise threads like Windows does.
  boot.kernelModules = [ "ntsync" ];
}
