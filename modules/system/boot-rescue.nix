{
  config,
  lib,
  pkgs,
  vars,
  ...
}:

let
  tries = 3;
  boot-rescue = pkgs.boot-rescue.override { inherit tries; };

  french = lib.hasPrefix "fr" vars.locale;
  title =
    if french then
      "Ton PC est revenu à la version d'avant"
    else
      "Your computer went back to the version before";
  text =
    if french then
      "La dernière mise à jour n'a pas démarré. Tes fichiers sont intacts. Attends la prochaine mise à jour, ou réessaie avec : sudo boot-rescue retry"
    else
      "The last update did not start. Your files are safe. Wait for the next update, or try again with: sudo boot-rescue retry";
in
lib.mkIf vars.bootRescue {
  # ---- Start Rescue ---- #
  # A new version of the system has three chances to reach the login screen. After that, the start menu takes another
  # version by itself. It protects from the second version that has this choice, and does not see a login screen that
  # is there but stays black.
  boot.loader.systemd-boot.bootCounting = {
    enable = true;
    inherit tries;
  };

  environment.systemPackages = [ boot-rescue ];

  systemd.services.boot-rescue-check = {
    description = "Check that this version of the system reached the login screen";
    requiredBy = [ "boot-complete.target" ];
    before = [ "boot-complete.target" ];
    after = [ "display-manager.service" ];
    # An update must not judge the version that is already running.
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${lib.getExe boot-rescue} check";
    };
  };

  # ---- Message ---- #
  # Only root can read /boot: one service looks, the other one tells the person, once per version.
  systemd.services.boot-rescue-report = {
    description = "Look for a version of the system that did not start";
    wantedBy = [ "multi-user.target" ];
    before = [ "display-manager.service" ];
    unitConfig.RequiresMountsFor = config.boot.loader.efi.efiSysMountPoint;
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe boot-rescue} report";
    };
  };

  systemd.user.services.boot-rescue-message = {
    description = "Tell that the computer went back to an older version";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = "/run/nihilityos/boot-rescue";
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "nihilityos";
      Restart = "on-failure";
      RestartSec = 10;
    };
    startLimitIntervalSec = 600;
    startLimitBurst = 20;
    # The shell may not show the notifications yet: it is tried again until one does.
    script = ''
      told="$STATE_DIRECTORY/boot-rescue"
      if ! ${pkgs.diffutils}/bin/cmp -s /run/nihilityos/boot-rescue "$told"; then
        ${pkgs.libnotify}/bin/notify-send -u critical -a NihilityOS -i nihility-center ${
          lib.escapeShellArgs [
            title
            text
          ]
        }
        cp /run/nihilityos/boot-rescue "$told"
      fi
    '';
  };
}
