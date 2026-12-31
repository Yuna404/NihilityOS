{
  lib,
  osConfig,
  pkgs,
  vars,
  ...
}:

let
  config-backup = pkgs.config-backup.override { copyTo = vars.backupCopy; };
in
{
  # ---- Fish ---- #
  programs.fish = {
    enable = true;

    shellAliases = {
      # Misc
      btw = "echo I use nixos, btw";

      # Rebuild
      rb = "nh os switch";
      rbb = "nh os boot";

      # Updates
      # An update saves the configuration first, "backup" opens the menu to restore it.
      save = "${config-backup}/bin/config-backup ~/${vars.configDir} save";
      backup = "${config-backup}/bin/config-backup ~/${vars.configDir} restore";
      upd = "save && nix flake update --flake ~/${vars.configDir}";
      upall = "upd && rbb";

      # Maintenance
      dl = "nh clean all --keep-since 7d --keep 5";
      opti = "sudo nix-store --optimise";
      trim = "sudo fstrim -av";
      clean = "dl && opti && trim";

      # Storage
      disk = "df -h / /boot";
      store = "sudo du -sh /nix/store";
      ratio = "sudo ${pkgs.compsize}/bin/compsize /nix/store";

      # Boot
      bootlist = "sudo bootctl --no-pager list";
      gens = "sudo nix-env -p /nix/var/nix/profiles/system --list-generations";

      # Diagnostics
      failed = "systemctl --failed; systemctl --user --failed";
      errors = "sudo journalctl -b -p err --no-pager";
      gpu = if osConfig.hardware.nvidia.enabled then "nvidia-smi" else "${pkgs.nvtop}/bin/nvtop";
      kernel = "uname -r";

      # SSH: servers do not know our terminal
      ssh = "env TERM=xterm-256color ssh";

      # Logs
      logclean = "sudo journalctl --rotate && sudo journalctl --vacuum-size=200M";
    };

    plugins = lib.optionals vars.dotfiles [
      {
        name = "tide";
        src = pkgs.fishPlugins.tide.src;
      }
    ];

    interactiveShellInit = ''
      set fish_greeting ""
    ''
    + lib.optionalString vars.dotfiles "fastfetch";
  };
}
