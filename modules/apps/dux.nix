{ ... }:

{
  # ---- Files And Editor ---- #
  programs = {
    dux-files = {
      enable = true;
      systemd.enable = false;
      portal.enable = true;
    };

    dux-edit.enable = true;
  };
}
