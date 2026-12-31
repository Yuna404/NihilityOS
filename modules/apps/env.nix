{ ... }:

{
  environment.variables = {
    # ---- Editor ---- #
    VISUAL = "zeditor --wait";

    # ---- Qt Theme ---- #
    QT_QPA_PLATFORMTHEME = "qtengine";

    # ---- Portals ---- #
    # GTK apps use the file chooser of the file manager.
    GTK_USE_PORTAL = "1";
    GDK_DEBUG = "portals";
  };
}
