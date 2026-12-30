{ config, pkgs, lib, ... }:

{
  # The overlay for access-nix is now handled in the root flake.nix

  # waytray is WM-only; keep its position/package unchanged for WM hosts.
  environment.systemPackages = [
    pkgs.access-launcher
    pkgs.universal-startup-manager
  ] ++ lib.optional (!config.services.desktopManager.gnome.enable) pkgs.waytray ++ [
    pkgs.gtkmud
    pkgs.emacs-pgtk
    pkgs.espeakup
    pkgs.access-os-artwork
  ];

  services.emacs.enable = true;
  services.emacs.package = pkgs.emacs-pgtk;

}
