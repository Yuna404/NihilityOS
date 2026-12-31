{ lib, pkgs, vars, ... }:

{
  # ---- Your Apps ---- #
  # Nihility Center installs the simple apps. Write here the ones it cannot manage.
  users.users.${vars.username}.packages =
    with pkgs;
    [
      # hello
    ]
    # The browser of the ready-made desktop.
    ++ lib.optional (vars.shell != "none") flakes.ardia;

  # ---- Your Options ---- #
  # programs.localsend.enable = true;
}
