{ lib, pkgs, ... }:

let
  prefixes = [
    "%h/.local/share/Steam/steamapps/compatdata"
    "%h/Games/Heroic/Prefixes"
  ];
in
{
  # ---- Prefix Dedupe ---- #
  # Every Windows game has its own prefix with the same files inside.
  # Once a week, identical files are stored only once.
  systemd.user.services.prefix-dedupe = {
    description = "Share identical files between game prefixes";
    unitConfig.ConditionPathExists = map (path: "|${path}") prefixes;
    serviceConfig = {
      Type = "oneshot";
      Nice = 19;
      IOSchedulingClass = "idle";
      CacheDirectory = "prefix-dedupe";
      ExecStart = "${pkgs.duperemove}/bin/duperemove -drq --hashfile=%C/prefix-dedupe/hashes.db ${lib.concatStringsSep " " prefixes}";
    };
  };

  systemd.user.timers.prefix-dedupe = {
    description = "Dedupe game prefixes every week";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
      RandomizedDelaySec = "15min";
    };
  };
}
