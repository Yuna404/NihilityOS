{
  config,
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Full Boot Partition ---- #
  # Fewer versions in the start menu, instead of an update that fails.
  options.system.build.installBootLoader = lib.mkOption {
    apply =
      installer:
      pkgs.install-boot.override {
        inherit installer;
        limit = config.boot.loader.systemd-boot.configurationLimit;
        esp = config.boot.loader.efi.efiSysMountPoint;
      };
  };

  # ---- Bootloader ---- #
  config.boot.loader = {
    timeout = 5;
    grub.enable = false;

    systemd-boot = {
      enable = true;
      configurationLimit = 10;

      # Adds Windows to the boot menu when it is installed on this computer.
      extraInstallCommands = "${lib.getExe pkgs.windows-boot} ${config.boot.loader.efi.efiSysMountPoint} ${vars.locale} || true";
    };

    efi = {
      canTouchEfiVariables = false;
      efiSysMountPoint = "/boot";
    };
  };

  # ---- Recovery ---- #
  # Keeps the Alt+SysRq shortcuts, useful when the system is frozen.
  config.boot.kernel.sysctl = {
    "kernel.nmi_watchdog" = 0;
    "kernel.sysrq" = 1;
  };

  # ---- Temporary Files ---- #
  config.boot.tmp.cleanOnBoot = true;
}
