# The NihilityOS USB drive: KDE Plasma, with the installer open.
{
  self,
  lib,
  pkgs,
  modulesPath,
  ...
}:

let
  inherit (self.packages.x86_64-linux) nihility-install;
  installer = self.packages.x86_64-linux.default;

  # The same caches as the installed system, so the installation downloads instead of compiling.
  template = import ../../modules/system/nix.nix {
    inputs = { };
    vars = {
      username = "nixos";
      configDir = ".local/share/nihilityos";
    };
  };

  # ---- Pictures ---- #
  background =
    pkgs.runCommand "nihility-live-background.png" { nativeBuildInputs = [ pkgs.librsvg ]; }
      ''
        cp ${../data/live-background.svg} live-background.svg
        cp ${../data/nihility.svg} nihility.svg
        rsvg-convert --width 1920 --height 1080 live-background.svg --output $out
      '';
  logo = pkgs.runCommand "nihility-live-logo.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    rsvg-convert --width 160 --height 160 ${../data/nihility.svg} --output $out
  '';

  startMenu =
    pkgs.runCommand "nihility-grub-theme"
      {
        nativeBuildInputs = [
          pkgs.grub2
          pkgs.imagemagick
        ];
      }
      ''
        mkdir $out
        cp ${../data/grub-theme.txt} $out/theme.txt
        cp ${background} $out/background.png
        magick -size 1x1 xc:'#ff4769' PNG32:$out/select_c.png
        font=$(find ${pkgs.inter} -name 'InterVariable.ttf' -print -quit)
        grub-mkfont --name Inter --size 20 --output $out/regular.pf2 "$font"
        grub-mkfont --name Inter --bold --size 48 --output $out/bold.pf2 "$font"
      '';

  # ---- Keyboard ---- #
  # The window calls it when a layout is chosen.
  keyboard = pkgs.writeShellApplication {
    name = "nihility-live-keyboard";
    runtimeInputs = [ pkgs.kdePackages.kconfig ];
    # "--notify" makes KWin read the file again.
    text = ''
      kwriteconfig6 --file kxkbrc --group Layout --key Use true
      kwriteconfig6 --notify --file kxkbrc --group Layout --key VariantList "''${2:-}"
      kwriteconfig6 --notify --file kxkbrc --group Layout --key LayoutList "$1"
    '';
  };

  # ---- Session ---- #
  session = pkgs.writeShellScript "nihility-live-session" ''
    plasma-apply-wallpaperimage ${background} || true
    exec ${lib.getExe installer}
  '';
in
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-graphical-base.nix" ];

  # The installer only writes on real disks when this file is there.
  environment.etc."nihility-live".text = "";

  # ---- Name ---- #
  system.nixos.distroName = "NihilityOS";
  networking.hostName = "nihility-live";
  # The date tells two images apart on a USB drive.
  image.baseName = lib.mkForce "nihilityos-live-${builtins.substring 0 12 self.lastModifiedDate}";
  isoImage = {
    volumeID = "NIHILITYOS";
    edition = "plasma6";
    grubTheme = startMenu;
    splashImage = background;
    efiSplashImage = background;
  };
  boot.plymouth.logo = logo;

  # ---- Desktop ---- #
  services.desktopManager.plasma6 = {
    enable = true;
    enableQt5Integration = false;
  };
  services.displayManager = {
    # On a slow computer the first session can time out: it tries again instead of asking a password.
    plasma-login-manager = {
      enable = true;
      settings.Autologin.Relogin = true;
    };
    autoLogin = {
      enable = true;
      user = "nixos";
    };
  };
  programs.kde-pim.enable = false;
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    plasma-workspace-wallpapers
    elisa
    khelpcenter
  ];
  environment.etc = {
    "xdg/kdeglobals".text = ''
      [KDE]
      LookAndFeelPackage=org.kde.breezedark.desktop
      [General]
      ColorScheme=BreezeDark
      AccentColor=255,71,105
    '';
    # A long installation must not end behind a locked or sleeping screen.
    "xdg/kscreenlockerrc".text = ''
      [Daemon]
      Autolock=false
      LockOnResume=false
    '';
    "xdg/powerdevilrc".text = ''
      [AC][SuspendAndShutdown]
      AutoSuspendAction=0
      LidAction=0
      [Battery][SuspendAndShutdown]
      AutoSuspendAction=0
      LidAction=0
    '';
    "xdg/autostart/nihility-installer.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=NihilityOS
      Exec=${session}
    '';
  };
  systemd.tmpfiles.settings."10-installer" = {
    "/home/nixos/Desktop".d = {
      user = "nixos";
      group = "users";
      mode = "0755";
    };
    "/home/nixos/Desktop/nihility-installer.desktop"."L+".argument =
      "${installer}/share/applications/nihility-installer.desktop";
  };

  # ---- Programs ---- #
  environment.systemPackages = [
    installer
    nihility-install
    keyboard
    pkgs.kdePackages.partitionmanager
  ];
  environment.defaultPackages = lib.mkForce [
    pkgs.firefox
    pkgs.nano
  ];
  documentation.nixos.enable = lib.mkOverride 50 false;
  documentation.doc.enable = false;

  # The memory holds the live system and the plans of the new one: compressed, 8 GB are enough.
  zramSwap.enable = true;

  # Nobody needs to enter the live system from the network.
  services.openssh.enable = false;

  # ---- Nix ---- #
  nixpkgs.hostPlatform = "x86_64-linux";
  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    inherit (template.nix.settings)
      experimental-features
      download-buffer-size
      substituters
      trusted-public-keys
      ;
  };
}
