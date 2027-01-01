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

  # Native Hyprland 0.57 Lua plugin declaration: Hyprland manages
  # loading/reloading it, with the ABI-matched Access-nix output in
  # the closure. Keep user config untouched, including existing users
  # whose config was seeded before the announcer was packaged.
  # The launcher installs this generated entry point beside their
  # config so relative require paths and config watching still work.
  # Alek's Linda launch bind (Super+Alt+N) lives here too, for the
  # same reason: it is this configuration's bind, not the user's,
  # and it names the packaged reader by its store path.
  wmEntryPoint = pkgs.writeText "access-os-nixos-hyprland.lua" ''
    hl.plugin.load("${pkgs.hypr-access-announcer}/lib/hypr-access/hypr-access-announcer.so")
    hl.bind("SUPER + ALT + N", hl.dsp.exec_cmd("${pkgs.lnvda}/bin/linda"), { description = "Linda (NVDA) screen reader" })
    -- Lazy XWayland, as in Omarchy's quattro branch: the X server
    -- starts when the first X11 client connects instead of sitting
    -- resident from login. Set here so it holds even for users whose
    -- seeded config predates the shipped tree gaining the default.
    hl.config({ xwayland = { lazy = true } })
    require("./hyprland.lua")
  '';

  # The shipped tree with its FHS paths rewritten: the seed's
  # defaults directory and the launcher's seed/Hyprland paths point
  # into this store path and at nixpkgs' Hyprland, so the scripts
  # keep their shipped shape. The seed's migration-runner call
  # points at the access-os-cli package (Access-nix), so pending
  # migrations run at session start as on the RPM images. The
  # seeded autostart.lua's seed invocation is rewritten the same
  # way (it is the every-login entry point for the seed).
  wmFiles = pkgs.runCommand "access-os-wm-hyprland" { } ''
    mkdir -p $out/bin $out/libexec $out/share/access-os $out/share/wayland-sessions
    cp -r ${cfgTree}/usr/share/access-os/wm-hyprland $out/share/access-os/wm-hyprland
    chmod -R u+w $out/share/access-os/wm-hyprland
    substituteInPlace $out/share/access-os/wm-hyprland/defaults/hypr/accessos/autostart.lua \
      --replace-fail "/usr/libexec/access-os-hyprland-seed" \
        "$out/libexec/access-os-hyprland-seed" \
      --replace-fail "/usr/libexec/access-os-sound-play" \
        "${pkgs.access-os-cli}/libexec/access-os-sound-play" \
      --replace-fail "/usr/libexec/access-os-waytray-supervise" \
        "${pkgs.access-os-cli}/libexec/access-os-waytray-supervise"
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
      --replace-fail 'exec /usr/bin/Hyprland' \
        'install -m644 ${wmEntryPoint} "$HOME/.config/hypr/.access-os-nixos.lua"
    exec ${pkgs.hyprland}/bin/Hyprland --config "$HOME/.config/hypr/.access-os-nixos.lua"'
    substituteInPlace $out/share/wayland-sessions/accessos-hyprland.desktop \
      --replace-fail "/usr/bin/access-os-hyprland-session" \
        "$out/bin/access-os-hyprland-session"
  '';

  # The session's compiled GSettings schemas, packaged the way
  # nixpkgs' own desktop overrides are - the MATE/GNOME
  # nixos-gsettings-overrides pattern. Two things are compiled
  # together into one gsettings-schemas dir, and wm.nix points
  # NIX_GSETTINGS_OVERRIDES_DIR at it below (the patched glib
  # prepends that dir to its schema sources):
  #   * the tree's Caja gschema override (wm/usr/share/glib-2.0/
  #     schemas/60-access-os-caja.gschema.override: Caja is the
  #     session's file manager, never its desktop handler),
  #     together with the schemas it overrides (Caja's and
  #     mate-desktop's) - the original purpose of this dir;
  #   * gsettings-desktop-schemas. The bare WM session links no
  #     org.gnome.desktop schemas into any profile schema path,
  #     so gsettings in the session answered "No such schema:
  #     org.gnome.desktop.sound" and Release 10's Ocean
  #     migration could not set theme-name (and recorded itself
  #     done anyway; Release 11's 2026122901 repairs that).
  #     Compiling the desktop schemas into this dir makes them
  #     reachable in the session, greeter included.
  wmSchemas = pkgs.runCommand "access-os-wm-gsettings-overrides" { } ''
    data_dir="$out/share/gsettings-schemas/access-os-wm-overrides"
    schema_dir="$data_dir/glib-2.0/schemas"
    mkdir -p "$schema_dir"
    cp "${pkgs.glib.getSchemaPath pkgs.caja}"/*.xml "$schema_dir"
    cp "${pkgs.glib.getSchemaPath pkgs.mate-desktop}"/*.xml "$schema_dir"
    cp "${pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas}"/*.xml "$schema_dir"
    install -m644 ${inputs.access-os-config}/wm/usr/share/glib-2.0/schemas/60-access-os-caja.gschema.override \
      "$schema_dir/60-access-os-caja.gschema.override"
    chmod -R a+w "$data_dir"
    ${pkgs.glib.dev}/bin/glib-compile-schemas --strict "$schema_dir"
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
  imports = [ ./a11y-env.nix ];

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

  # The greeter user needs a writable home. The greetd module
  # creates it as a system user with no home set, so it lands on
  # /var/empty (mode 555, root-owned). Orca - which waygreet
  # spawns in the greeter session - creates its prefs dirs under
  # $HOME/.local/share at startup (orca 51.1's
  # _create_prefs_dirs) and exits on the uncaught
  # PermissionError when it cannot: greeter Orca died ~0.2 s
  # after spawn with "PermissionError: [Errno 1] Operation not
  # permitted: '/var/empty/.local'" (Dec 29 greeter diagnosis -
  # strace of a fresh greeter start), leaving a zombie waygreet
  # never reaps, which then also blocks any later
  # `orca --replace` (its cleanup() pgrep-matches the zombie
  # forever). The WM images' greeter user has a real home;
  # match that.
  users.users.greeter = {
    home = "/var/lib/greeter";
    createHome = true;
  };

  # Session components the shipped config starts by name - the
  # whole way* family and the access-os CLI, all packaged in
  # Access-nix at their Fedora versions (Dec 27, 2026): the
  # autostart's wayshell-panel, waytray-daemon + waytray (via
  # common/desktop/access.nix), waynotify, wayclip-daemon +
  # wayclip (waysounds stays packaged with the family but is
  # no longer autostarted on Hyprland - Release 11; it speaks
  # only MiracleWM's IPC); the bindings' waynotify-client,
  # wayvol, access-os, access-os-hotkeys and access-os-logoff;
  # and waylock behind `access-os lock` and hypridle's lock_cmd.
  # wayosd ships with the family as on the Fedora image (the
  # spoken volume/brightness announcements).
  # glib is here for its gsettings binary: the config tree's
  # migrations run at session start and call gsettings by
  # name (Release 10's 2026122801 selects the sound theme
  # with it). kdePackages.ocean-sound-theme provides the
  # Ocean theme files that migration selects
  # (share/sounds/ocean in the system profile).
  environment.systemPackages = with pkgs; [
    wmFiles
    wmSchemas
    hypridle
    foot
    caja
    brightnessctl
    glib
    kdePackages.ocean-sound-theme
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
    skelHypr) // {
    # The skel autostart.lua is byte-identical to the defaults
    # copy in the tree; source it from wmFiles instead, where its
    # /usr/libexec seed path is rewritten to the store seed, so
    # new accounts get the same working every-login seeding and
    # migration pass as seeded existing accounts.
    "skel/.config/hypr/accessos/autostart.lua".source =
      wmFiles + "/share/access-os/wm-hyprland/defaults/hypr/accessos/autostart.lua";
  };

  # Session accessibility wiring (GTK_MODULES and
  # ACCESSIBILITY_ENABLED) is set in a11y-env.nix, shared with
  # the GNOME module.
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    # Where the patched glib looks for vendor GSettings
    # overrides - the schemas compiled into wmSchemas above
    # (the Caja override plus gsettings-desktop-schemas; the
    # same mechanism the GNOME and MATE modules use for their
    # nixos-gsettings-overrides).
    NIX_GSETTINGS_OVERRIDES_DIR =
      "${wmSchemas}/share/gsettings-schemas/access-os-wm-overrides/glib-2.0/schemas";
  };

  # NixOS's default pathsToLink does not cover wayland-sessions,
  # so without this the session .desktop file wmFiles ships never
  # lands in the system profile - and waygreet's extra_dirs entry
  # above points at exactly that directory.
  environment.pathsToLink = [ "/share/wayland-sessions" ];

  # The AT-SPI accessibility bus. On the WM images the bus is a
  # systemd user unit from the distro at-spi2-core package; the
  # NixOS module does the equivalent wiring: it links
  # at-spi2-core's D-Bus services (org.a11y.Bus) and its
  # at-spi-dbus-bus systemd user unit into the system profile.
  # Without it nothing provides org.a11y.Bus, and Orca - in the
  # user session and in waygreet's greeter session alike - died
  # on startup with dasbus' "The name is not activatable"
  # (Dec 28 boot test). The module's disabled branch is also
  # what sets NO_AT_BRIDGE=1 / GTK_A11Y=none, both seen set in
  # the boot-test session, which is why this is an enable and
  # not just a package add. (GNOME hosts get the same module
  # from gnome.nix's own dependency chain; this is wm.nix-only,
  # so they do not drift.)
  services.gnome.at-spi2-core.enable = true;
}
