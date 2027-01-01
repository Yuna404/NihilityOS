{ pkgs, vars, ... }:

{
  # ---- Automount ---- #
  # Mounts the internal disks in /mnt before the login screen.
  environment.systemPackages = [ pkgs.disk-automount ];

  systemd.services.disk-automount = {
    description = "Auto-mount internal data drives and safely repair dirty NTFS drives";
    after = [ "local-fs.target" ];
    before = [ "display-manager.service" ];
    wantedBy = [ "multi-user.target" ];
    environment.MOUNT_USER = vars.username;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.disk-automount}/bin/disk-automount";
    };
  };
}
