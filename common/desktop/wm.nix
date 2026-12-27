# Hyprland WM desktop setup - the WM counterpart of gnome.nix
# (Dec 27, 2026). A desktop host imports exactly one desktop
# module: gnome.nix for GNOME, or this one for the Access OS WM
# setup. The shared modules (users, packages, audio, access,
# samba, system76, ollama) are imported by the host either way.
#
# The session config is the wm-hyprland tree from Boo15mario/
# access-os-config (the same tree the Fedora/Tumbleweed WM images
# ship), sourced through the access-os-config flake input - no
# vendored copy in this repo.

{ config, pkgs, inputs, ... }:

let
  cfgTree = inputs.access-os-config + "/wm-hyprland";

  # The shipped tree with its FHS paths rewritten: the seed's
  # defaults directory and the launcher's seed/Hyprland paths point
  # into this store path and at nixpkgs' Hyprland, so the scripts
  # keep their shipped shape. (The seed also calls
  # /usr/libexec/access-os-wm-migrate - the access-os CLI family
  # has no Nix package yet; the seed invokes it with || true, so
  # migrations simply do not run until it is packaged.)
  wmFiles = pkgs.runCommand "access-os-wm-hyprland" { } ''
    mkdir -p $out/bin $out/libexec $out/share/access-os $out/share/wayland-sessions
    cp -r ${cfgTree}/usr/share/access-os/wm-hyprland $out/share/access-os/wm-hyprland
    chmod -R u+w $out/share/access-os/wm-hyprland
    install -Dm755 ${cfgTree}/usr/libexec/access-os-hyprland-seed \
      $out/libexec/access-os-hyprland-seed
    install -Dm755 ${cfgTree}/usr/bin/access-os-hyprland-session \
      $out/bin/access-os-hyprland-session
    install -Dm644 ${cfgTree}/usr/share/wayland-sessions/accessos-hyprland.desktop \
      $out/share/wayland-sessions/accessos-hyprland.desktop
    substituteInPlace $out/libexec/access-os-hyprland-seed \
      --replace-fail "/usr/share/access-os/wm-hyprland" \
        "$out/share/access-os/wm-hyprland"
    substituteInPlace $out/bin/access-os-hyprland-session \
      --replace-fail "/usr/libexec/access-os-hyprland-seed" \
        "$out/libexec/access-os-hyprland-seed" \
      --replace-fail "/usr/bin/Hyprland" "${pkgs.hyprland}/bin/Hyprland"
    substituteInPlace $out/share/wayland-sessions/accessos-hyprland.desktop \
      --replace-fail "/usr/bin/access-os-hyprland-session" \
        "$out/bin/access-os-hyprland-session"
  '';

  # Files the RPM package seeds through /etc/skel (kept identical
  # to the tree's defaults; the seed script covers existing
  # accounts on first login).
  skelHypr = [
    "hyprland.lua"
    "hypridle.conf"
    "accessos/autostart.lua"
    "accessos/bindings.lua"
    "accessos/clipboard.lua"
    "accessos/input.lua"
    "accessos/looknfeel.lua"
    "accessos/monitors.lua"
  ];
in
{
  # Hyprland. nixpkgs at the current pin ships 0.57.2 - the exact
  # version the shipped Lua config targets (0.57 reads only
  # hyprland.lua). Set the defaults we depend on explicitly.
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  # Greeter: greetd. The WM images' greeter is waygreet, which is
  # packaged neither in nixpkgs nor in Access-nix yet, so for now
  # greetd starts the Access OS Hyprland session directly for the
  # session user - no greeter UI, no password prompt. Once
  # waygreet is packaged, the default_session command swaps to
  # it and this goes back to being a normal greeter setup.
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${wmFiles}/bin/access-os-hyprland-session";
      user = "alek";
    };
  };

  # Session components the shipped config starts by name.
  # waytray is Alek's own package (Access-nix; also in
  # common/desktop/access.nix) and hypridle is started by the
  # config's autostart, as on the RPM images. The rest of the
  # way* family the autostart names - wayshell-panel,
  # wayshell-launcher, waynotify, wayclip, waysounds, wayvol -
  # and the access-os CLI have no Nix packages yet, so those
  # autostart entries and bindings stay inert until they are
  # packaged in Access-nix.
  environment.systemPackages = with pkgs; [
    wmFiles
    hypridle
    foot
    caja
    brightnessctl
  ];

  # /etc/skel seed, mirroring the RPM package.
  environment.etc = builtins.listToAttrs (map
    (f: {
      name = "skel/.config/hypr/${f}";
      value.source = cfgTree + "/etc/skel/.config/hypr/${f}";
    })
    skelHypr);

  # Session accessibility wiring - the same values gnome.nix
  # sets for the GNOME session (GTK a11y modules, accessibility
  # flag, Wayland for Electron/Chromium apps).
  environment.variables = {
    GTK_MODULES = "gail:atk-bridge:canberra-gtk-module";
    ACCESSIBILITY_ENABLED = "1";
  };
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };
}
