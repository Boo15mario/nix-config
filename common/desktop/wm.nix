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

{ config, lib, pkgs, inputs, ... }:

let
  cfgTree = inputs.access-os-config + "/wm-hyprland";

  # The shipped tree with its FHS paths rewritten: the seed's
  # defaults directory and the launcher's seed/Hyprland paths point
  # into this store path and at nixpkgs' Hyprland, so the scripts
  # keep their shipped shape. The seed's migration-runner call
  # points at the access-os-cli package (Access-nix), so pending
  # migrations run at session start as on the RPM images.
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
        "$out/share/access-os/wm-hyprland" \
      --replace-fail "/usr/libexec/access-os-wm-migrate" \
        "${pkgs.access-os-cli}/libexec/access-os-wm-migrate"
    substituteInPlace $out/bin/access-os-hyprland-session \
      --replace-fail "/usr/libexec/access-os-hyprland-seed" \
        "$out/libexec/access-os-hyprland-seed" \
      --replace-fail "/usr/bin/Hyprland" "${pkgs.hyprland}/bin/Hyprland"
    substituteInPlace $out/share/wayland-sessions/accessos-hyprland.desktop \
      --replace-fail "/usr/bin/access-os-hyprland-session" \
        "$out/bin/access-os-hyprland-session"
  '';

  # waygreet's settings: the shipped etc/greetd/waygreet.toml
  # from access-os-config, with the two values that cannot be
  # FHS paths on NixOS adjusted - Orca's store path (waygreet's
  # compiled-in default is /usr/bin/orca) and the system
  # profile's session directory as an extra session dir
  # (waygreet otherwise scans only /usr/share/wayland-sessions).
  waygreetToml =
    lib.replaceStrings
      [ "[accessibility]" ]
      [ "[accessibility]\norca_path = \"${pkgs.orca}/bin/orca\"" ]
      (builtins.readFile (inputs.access-os-config + "/etc/greetd/waygreet.toml"))
    + ''

      [sessions]
      extra_dirs = [ "/run/current-system/sw/share/wayland-sessions" ]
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

  # Greeter: greetd + waygreet (Access-nix), wired the way the WM
  # images wire it: waygreet runs inside cage under
  # dbus-run-session, as the greeter user, so Orca and PipeWire
  # come up in the greeter session. The session list waygreet
  # offers comes from the wayland-sessions directories; the
  # shipped session desktop file lands in the system profile's
  # share/wayland-sessions via wmFiles below.
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.dbus}/bin/dbus-run-session ${pkgs.cage}/bin/cage -s -- ${pkgs.waygreet}/bin/waygreet";
      user = "greeter";
    };
  };

  # Session components the shipped config starts by name - the
  # whole way* family and the access-os CLI, all packaged in
  # Access-nix at their Fedora versions (Dec 27, 2026): the
  # autostart's wayshell-panel, waytray-daemon + waytray (via
  # common/desktop/access.nix), waynotify, wayclip-daemon +
  # wayclip and waysounds; the bindings' waynotify-client,
  # wayvol, access-os, access-os-hotkeys and access-os-logoff;
  # and waylock behind `access-os lock` and hypridle's lock_cmd.
  # wayosd ships with the family as on the Fedora image (the
  # spoken volume/brightness announcements).
  environment.systemPackages = with pkgs; [
    wmFiles
    hypridle
    foot
    caja
    brightnessctl
    waygreet
    wayshell
    waynotify
    wayclip
    waysounds
    wayvol
    wayosd
    waylock
    access-os-cli
  ];

  # /etc/skel seed, mirroring the RPM package, plus the
  # waygreet settings file (see waygreetToml above).
  environment.etc = {
    "greetd/waygreet.toml".text = waygreetToml;
  } // builtins.listToAttrs (map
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
