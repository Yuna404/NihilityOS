{ ... }:

{
  # ---- Logs ---- #
  services.journald.settings.Journal.SystemMaxUse = "300M";

  # ---- Crash Dumps ---- #
  # What an app was doing when it crashed: "coredumpctl" lists them, only on this computer. The text goes in the logs.
  # The memory of the app is kept too: 500 MB for all of them, two weeks at most. A big game only leaves its name.
  systemd.coredump.settings.Coredump = {
    ProcessSizeMax = "1G";
    ExternalSizeMax = "500M";
    MaxUse = "500M";
    KeepFree = "5G";
  };
}
