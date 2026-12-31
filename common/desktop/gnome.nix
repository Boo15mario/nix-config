# GNOME desktop setup - extracted verbatim from the desktop hosts'
# configuration.nix bodies (Dec 27, 2026), where this block was
# duplicated identically in boo76, boo76-main and hp-boo.
# A desktop host imports exactly one desktop module: this one for
# GNOME, or wm.nix for the Hyprland WM setup.

{ config, pkgs, ... }:

{
  imports = [ ./a11y-env.nix ];

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  environment.systemPackages = [ pkgs.gnomeExtensions.appindicator ];

  # Access OS branding 1.3 (Boo15mario/access-os-obs,
  # access-os-branding/gdm/00-access-os): dconf settings, not a
  # replacement Shell resource. The existing Access-nix artwork
  # package already ships the byte-identical Braille Dots image.
  # Preserve the source theme verbatim except for /usr -> store URIs.
  # NixOS generates the GDM dconf profile including these databases
  # and the vendor defaults; no Tumbleweed-specific profile override.
  # As on the distro, Shell versions which don't draw a greeter
  # background will retain their stock backdrop despite these values.
  programs.dconf.profiles.gdm.databases = [
    {
      settings = {
        "org/gnome/desktop/background" = {
          picture-uri = "file://${pkgs.access-os-artwork}/share/backgrounds/access-os/wallpaper-braille-dots.png";
          picture-uri-dark = "file://${pkgs.access-os-artwork}/share/backgrounds/access-os/wallpaper-braille-dots.png";
          picture-options = "zoom";
        };
        "org/gnome/desktop/screensaver".picture-uri = "file://${pkgs.access-os-artwork}/share/backgrounds/access-os/wallpaper-braille-dots.png";
        "org/gnome/login-screen" = {
          banner-message-enable = true;
          banner-message-text = "Welcome to Access OS — Based on openSUSE";
        };
      };
    }
  ];
#services.desktopManager.plasma6.enable = true;
#services.displayManager.autoLogin.enable = true;
services.displayManager.defaultSession = "gnome";
services.gnome.at-spi2-core.enable = true;
services.gnome.gnome-keyring.enable = true;
environment.gnome.excludePackages = with pkgs; [
  gnome-tour
  gnome-weather
  gnome-clocks
  gnome-maps
  gnome-software
  epiphany
  gnome-calendar
  gnome-contacts
  geary
];
qt = {
  enable = true;
  platformTheme = "gnome";
  style = "breeze";
};
programs.dconf = {
  enable = true;
  profiles.user.databases = [
    {
      settings = {
        "org/gnome/desktop/interface" = {
          gtk-theme = "Breeze-Dark";
          icon-theme = "breeze-dark";
          cursor-theme = "Breeze_Dark";
          color-scheme = "prefer-dark";
        };
        "org/gnome/desktop/sound" = {
          theme-name = "ocean";
        };
        "org/gnome/shell" = {
          disable-user-extensions = false;
          enabled-extensions = pkgs.lib.gvariant.mkArray [
            pkgs.gnomeExtensions.appindicator.extensionUuid
            "no-overview@fthx"
            "notification-timeout@chlumskyvaclav.gmail.com"
            "overviewbackground@github.com.orbitcorrection"
          ];
        };
        # Alek's Linda launch shortcut (Super+Alt+N), the GNOME
        # counterpart of the WM session's Hyprland bind: a custom
        # keybinding naming the packaged reader by its store path.
        "org/gnome/settings-daemon/plugins/media-keys" = {
          custom-keybindings = pkgs.lib.gvariant.mkArray [
            "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
          ];
        };
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
          binding = "<Super><Alt>n";
          command = "${pkgs.lnvda}/bin/linda";
          name = "Linda (NVDA) screen reader";
        };
      };
    }
  ];
};

environment = {
  # GTK_MODULES and ACCESSIBILITY_ENABLED are set in
  # a11y-env.nix, shared with the WM module.
  # Helps Electron/Chromium apps behave on Wayland
  sessionVariables = {
    NIXOS_OZONE_WL = "1";
    KDE_COLOR_SCHEME = "BreezeDark";
  };
};
}
