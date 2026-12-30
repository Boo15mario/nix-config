# Session accessibility environment - shared by the GNOME
# (gnome.nix) and WM (wm.nix) desktop modules: both session
# types need the GTK accessibility modules loaded and the
# accessibility flag set. Kept in one module so the two
# sessions cannot drift apart on these values.

{ ... }:

{
  environment.variables = {
    GTK_MODULES = "gail:atk-bridge:canberra-gtk-module";
    ACCESSIBILITY_ENABLED = "1";
  };
}
