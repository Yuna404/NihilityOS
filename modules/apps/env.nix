{ ... }:

{
  environment.variables = {
    # ---- Editor ---- #
    VISUAL = "zeditor --wait";

    # ---- Qt Theme ---- #
    QT_QPA_PLATFORMTHEME = "qtengine";

    # ---- Portals ---- #
    # GTK apps use the file chooser of Dux Files.
    GTK_USE_PORTAL = "1";
    GDK_DEBUG = "portals";
  };
}
