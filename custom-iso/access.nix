{ config, pkgs, lib, ... }:

{
  # The overlay for access-nix is now handled in the root flake.nix

  environment.systemPackages = [
    pkgs.access-launcher
    pkgs.universal-startup-manager
    pkgs.waytray
    pkgs.gtkmud
    pkgs.emacs-pgtk
    pkgs.access-os-artwork
    pkgs.access-os-installer
    # Console speech on the ttys (the hosts carry this; the ISO dropped it).
    # nixpkgs has no espeakup service module - package only, as on the hosts.
    pkgs.espeakup
  ];

  services.emacs.enable = true;
  services.emacs.package = pkgs.emacs-pgtk;

}
