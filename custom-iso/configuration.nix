{ config, pkgs, modulesPath, ... }:

let
  # Desktop entry for access-os-installer (the package ships only a binary,
  # no .desktop file), so the live session has a launchable installer.
  installerDesktopItem = pkgs.makeDesktopItem {
    name = "access-os-installer";
    desktopName = "Install access-OS";
    exec = "access-os-installer";
    comment = "Install access-OS to disk";
    categories = [ "System" ];
  };
in
{
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-graphical-gnome.nix"
    ./access.nix
    ./audio.nix
  ];

  # Custom ISO boot settings
  image.fileName = "access-os-1.0.iso";
  isoImage.volumeID = "ACCESS_OS";
  
  # Official Branding
  system.nixos.distroId = "access-os";
  system.nixos.distroName = "access-OS";

  boot.plymouth = {
    enable = true;
    # access-OS's own theme (access-os-plymouth-theme in Access-nix, reached
    # via the same overlay as the other access packages).
    theme = "access-os-boot";
    themePackages = [ pkgs.access-os-plymouth-theme ];
  };
  boot.kernelParams = [ "quiet" "splash" ];
  boot.consoleLogLevel = 0;

  isoImage.syslinuxTheme = ''
    MENU TITLE access-OS Custom Installer
    MENU RESOLUTION 800 600
    MENU COLOR BORDER   30;44 #00000000 #00000000 none
    MENU COLOR SCREEN   37;40 #FF000000 #FF000000 none
    MENU COLOR TITLE    1;36;44 #FFFFFFFF #00000000 none
    MENU COLOR SEL      7;37;40 #FFFFFFFF #FFFF0000 all
    MENU COLOR UNSEL    37;44 #FFFFFFFF #00000000 none
    MENU COLOR HELP     37;40 #FFFFFFFF #00000000 none
    MENU COLOR TIMEOUT  1;37;40 #FFFFFFFF #00000000 none
  '';

  # Packages to include in the ISO
  environment.systemPackages = with pkgs; [
    # The installer, wired into the live session: desktop entry in the app
    # grid plus an autostart item so it launches at live-session login
    # (the pattern upstream uses for its installer).
    installerDesktopItem
    (makeAutostartItem {
      name = "access-os-installer";
      package = installerDesktopItem;
    })
    git
    jq
    aria2
    tesseract
    gedit
    caja
    orca
    lxterminal
    firefox
  ];

  programs.fuse.enable = true;
  programs.nix-ld.enable = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Enable accessibility features
  services.gnome.at-spi2-core.enable = true;

  # Braille: BRLTTY daemon for braille displays.
  services.brltty.enable = true;

  # Speech synthesis: speech-dispatcher enabled explicitly, not left as a
  # transitive dependency of Orca.
  services.speechd.enable = true;

  # Configure Orca to autostart
  services.desktopManager.gnome = {
    extraGSettingsOverrides = ''
      [org.gnome.desktop.a11y.applications]
      screen-reader-enabled=true
    '';
  };

  xdg.mime.defaultApplications = {
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "x-scheme-handler/about" = "firefox.desktop";
    "x-scheme-handler/unknown" = "firefox.desktop";
  };
  
  # Installer story: access-os-installer (see access.nix) is this ISO's only
  # installer. The stock Calamares variant module
  # (installation-cd-graphical-calamares-gnome.nix) is deliberately NOT
  # imported, and install-nixos.sh is not baked into the image - it stays in
  # the repo root as a personal tool for Alek's own hosts.
  
  # Optional: nicer console font for accessibility
  console.font = "latarcyrheb-sun32";
}
