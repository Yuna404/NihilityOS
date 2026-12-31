{ pkgs, vars, ... }:

{
  # ---- User ---- #
  users.users.${vars.username} = {
    isNormalUser = true;
    description = vars.username;
    shell = pkgs.fish;

    extraGroups = [
      "networkmanager"
      "wheel"
      "adbusers"
      "dialout"
      "uucp"
      "uinput"
      "video"
      "render"
      "lp"
    ];
  };

  # ---- Security ---- #
  security.polkit.enable = true;
  security.rtkit.enable = true;

  # ---- Limits ---- #
  # Audio apps and emulators can lock memory and run with a high priority.
  security.pam.loginLimits = [
    {
      domain = "@wheel";
      item = "memlock";
      type = "-";
      value = "unlimited";
    }
    {
      domain = "@wheel";
      item = "rtprio";
      type = "-";
      value = "95";
    }
  ];
}
