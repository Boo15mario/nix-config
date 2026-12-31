{ config, pkgs, lib, inputs, ... }:

{
  # The overlay for access-nix is now handled in the root flake.nix

  imports = [ inputs.access-nix.modules.linda-keyd ];

  # waytray is WM-only; keep its position/package unchanged for WM hosts.
  environment.systemPackages = [
    pkgs.access-launcher
    pkgs.universal-startup-manager
  ] ++ lib.optional (!config.services.desktopManager.gnome.enable) pkgs.waytray ++ [
    pkgs.gtkmud
    pkgs.emacs-pgtk
    pkgs.espeakup
    pkgs.access-os-artwork
    pkgs.lnvda
  ];

  # linda-keyd, Linda's key capture helper: on Wayland it is what
  # lets Linda take its keys at all (without it Linda speaks but
  # ignores its shortcuts). The module is Access-nix's (upstream
  # Linda's keyd module, its package defaulting to the lnvda
  # libraries build); the unit and polkit action come from that
  # package. Enabled here, with the reader, for both desktops.
  services.linda-keyd.enable = true;

  services.emacs.enable = true;
  services.emacs.package = pkgs.emacs-pgtk;

}
