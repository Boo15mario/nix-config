{ config, pkgs, lib, ... }:
{
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  # Do not ship gdm-settings on GNOME; retain the exact WM package list.
  environment.systemPackages = with pkgs; [
    nano # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    jq
    aria2
    python3
    ruby
    go
    ghc
    cabal-install
    jdk8
    jdk11
    jdk17
    jdk21
    gnumake
    gcc
    rustc
    cargo
    pkg-config
    nodejs
    texliveFull
    tesseract
    gh
    git
    gnome-extension-manager
    gnomeExtensions."no-overview"
    gnomeExtensions."notification-timeout"
    gnomeExtensions."overview-background"
    orca
      speechd
    playerctl
      quickemu
    ntfs3g
    libsecret
    libcanberra-gtk3
    corefonts
    vista-fonts
    kdePackages."breeze-gtk"
    kdePackages.breeze-icons
    kdePackages.breeze
    kdePackages.ocean-sound-theme
    sox
    fastfetch
    htop
    speedtest-cli
    muse-cli
    wineWow64Packages.stable
    winetricks
    lutris
  ] ++ lib.optional (!config.services.desktopManager.gnome.enable) pkgs.gdm-settings ++ (with pkgs; [
    # Printing and Samba
    hplip
    system-config-printer
    gutenprint
    cups-filters
    samba
    cifs-utils
    tailscale
    kdePackages.plasma-workspace-wallpapers
    pantheon.elementary-wallpapers
    mate-backgrounds
    pop-hp-wallpapers
    fedora-backgrounds.f32
    fedora-backgrounds.f33
    fedora-backgrounds.f34
    fedora-backgrounds.f35
    fedora-backgrounds.f36
    fedora-backgrounds.f37
    fedora-backgrounds.f38
    nixos-artwork.wallpapers.nineish
    nixos-artwork.wallpapers.catppuccin-mocha
    nixos-artwork.wallpapers.simple-dark-gray
  ]);


}
