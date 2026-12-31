{ ... }:

{
  # ---- Logs ---- #
  services.journald.settings.Journal.SystemMaxUse = "300M";

  # ---- Crash Dumps ---- #
  # A crashed game can leave several GB of dumps, none are kept.
  systemd.coredump.settings.Coredump = {
    Storage = "none";
    ProcessSizeMax = 0;
  };
}
