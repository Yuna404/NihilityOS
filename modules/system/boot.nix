{
  config,
  lib,
  pkgs,
  vars,
  ...
}:

{
  # ---- Bootloader ---- #
  boot.loader = {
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
  boot.kernel.sysctl = {
    "kernel.nmi_watchdog" = 0;
    "kernel.sysrq" = 1;
  };

  # ---- Temporary Files ---- #
  boot.tmp.cleanOnBoot = true;
}
