{ config, pkgs, modulesPath, ... }:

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
    theme = "nixos-bgrt";
    themePackages = [ pkgs.nixos-bgrt-plymouth ];
  };
  boot.kernelParams = [ "quiet" "splash" ];
  boot.consoleLogLevel = 0;
  boot.initrd.verbose = false;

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
    (writeShellScriptBin "install-nixos" (builtins.readFile ../install-nixos.sh))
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
  
  # Ensure the installer is available (should be by default in installation-cd-graphical-gnome, but explicit doesn't hurt if custom)
  # The module imported above provides 'calamares' or 'nixos-install' tools typically.
  
  # Optional: nicer console font for accessibility
  console.font = "latarcyrheb-sun32";
}
