{ ... }:

{
  # ---- Logs ---- #
  services.journald.settings.Journal.SystemMaxUse = "300M";

  # ---- Crash Dumps ---- #
  # What an app was doing when it crashed: "coredumpctl" lists them, only on this computer. The text goes in the logs.
  # The memory of the app is kept too: 500 MB for all of them, two weeks at most. MaxUse does not count the
  # newest one, so it is half for the old ones and half for the new one. A big game only leaves its name.
  systemd.coredump.settings.Coredump = {
    ProcessSizeMax = "1G";
    ExternalSizeMax = "250M";
    MaxUse = "250M";
    KeepFree = "5G";
  };
}
