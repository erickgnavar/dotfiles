# Edit this configuration file to define what should be installed on # your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, lib, pkgs, haru, helium, ... }:

let
  clipboardPicker = import ../clipboard-picker { inherit pkgs; };
in
{
  imports =
    [
      # Include the results of the hardware scan.
      /etc/nixos/hardware-configuration.nix
    ];

  nix.gc = {
    # Enable the automatic garbage collector
    automatic = true;
    # Remove generations older than two weeks once a week.
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # enable sound card
  boot.kernelParams = [ "snd-intel-dspcfg.dsp_driver=1" ];
  # clean tmp dir on restart
  boot.tmp.cleanOnBoot = true;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  # No cellular modem; skip the optional resident daemon NetworkManager enables by default.
  networking.modemmanager.enable = false;

  # Enable Bluetooth and the Blueman applet service.
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  # Required for Sunshine's VA-API hardware encoding.
  hardware.graphics.enable = true;

  services.sunshine = {
    enable = true;
    # Boot start disabled: start on demand with `systemctl --user start sunshine`.
    autoStart = false;
    openFirewall = true;
    capSysAdmin = true; # Required for DRM/KMS capture on Wayland.
    settings = {
      sunshine_name = "nixos";
      encoder = "vaapi";
    };
  };

  # Set your time zone.
  time.timeZone = "America/Mexico_City";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Configure keymap in X11
  services.xserver = {
    xkb = {
      variant = "mac";
      layout = "us";
      # Use Left Alt for macOS-style accent sequences.
      options = "lv3:lalt_switch";
    };
  };

  # Remap caps lock to esc
  services.keyd = {
    enable = true;
    keyboards = {
      default = {
        ids = [ "*" ];
        settings = {
          main = {
            capslock = "esc";
            # Swap Meta and Alt for laptop keyboard layouts. This is not
            # required on desktop computers with a custom keyboard.
            # leftmeta = "layer(alt)";
            # leftalt = "layer(meta)";
          };
        };
      };
    };
  };

  services.displayManager.sddm.wayland.enable = true;
  services.displayManager.sddm.enable = true;
  services.displayManager.sddm.package = pkgs.kdePackages.sddm;
  services.displayManager.sddm.theme = "sddm-astronaut-theme";
  services.displayManager.sddm.extraPackages = with pkgs.kdePackages; [
    qtmultimedia
  ];

  # enable keyring on unlock
  security.pam.services.sddm.enableGnomeKeyring = true;
  security.pam.services.quickshell-lockscreen = { };
  security.pam.services.wayvnc = { };
  # Give PipeWire realtime priority for low-latency, stable audio.
  security.rtkit.enable = true;

  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # Manage PipeWire devices, routing, and audio policy.
    wireplumber.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.erick = {
    isNormalUser = true;
    description = "Erick Navarro";
    # uinput allows Sunshine to create virtual keyboard and mouse devices.
    extraGroups = [ "networkmanager" "wheel" "docker" "libvirtd" "uinput" ];
    packages = with pkgs; [ ];
  };

  # Includes 32-bit graphics/audio support and Steam controller udev rules.
  programs.steam.enable = true;

  programs.zsh.enable = true;
  programs.ssh.startAgent = true;
  # Run externally distributed Linux binaries.
  programs.nix-ld.enable = true;

  services.espanso = {
    enable = true;
    package = pkgs.espanso-wayland;
    # The user service has an isolated PATH; system packages are not available to shell expansions.
    extraPackages = with pkgs; [ bash curl python3Packages.faker ];
  };
  services.gnome.gcr-ssh-agent.enable = false;

  users.users.erick.shell = pkgs.zsh;

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono # Includes Nerd Font symbols/icons; no symbols-only package needed.
    noto-fonts-color-emoji
  ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  environment.variables = {
    XCURSOR_THEME = "Bibata-Modern-Classic";
    XCURSOR_SIZE = "24";
  };

  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    extraPackages = with pkgs; [
      swayidle
      waybar
    ];
  };

  xdg.mime.defaultApplications = {
    "inode/directory" = "org.gnome.Nautilus.desktop";
    "text/plain" = "gvim.desktop";
    "text/x-log" = "gvim.desktop";
    "text/html" = "helium.desktop";
    "x-scheme-handler/http" = "helium.desktop";
    "x-scheme-handler/https" = "helium.desktop";
    "application/zip" = "org.gnome.FileRoller.desktop";
    "application/x-7z-compressed" = "org.gnome.FileRoller.desktop";
    "application/vnd.rar" = "org.gnome.FileRoller.desktop";
    "application/x-rar" = "org.gnome.FileRoller.desktop";
    "application/x-tar" = "org.gnome.FileRoller.desktop";
    "application/x-compressed-tar" = "org.gnome.FileRoller.desktop";
    "application/x-bzip-compressed-tar" = "org.gnome.FileRoller.desktop";
    "application/x-xz-compressed-tar" = "org.gnome.FileRoller.desktop";
    "application/pdf" = "org.pwmt.zathura.desktop";
    "image/avif" = "qimgv.desktop";
    "image/bmp" = "qimgv.desktop";
    "image/gif" = "qimgv.desktop";
    "image/jpeg" = "qimgv.desktop";
    "image/png" = "qimgv.desktop";
    "image/svg+xml" = "qimgv.desktop";
    "image/tiff" = "qimgv.desktop";
    "image/webp" = "qimgv.desktop";
    "video/mp4" = "mpv.desktop";
    "video/mpeg" = "mpv.desktop";
    "video/ogg" = "mpv.desktop";
    "video/quicktime" = "mpv.desktop";
    "video/webm" = "mpv.desktop";
    "video/x-m4v" = "mpv.desktop";
    "video/x-matroska" = "mpv.desktop";
    "video/x-msvideo" = "mpv.desktop";
    "video/x-ms-wmv" = "mpv.desktop";
  };

  xdg.portal = {
    enable = true;
    wlr = {
      # Automatically adds xdg-desktop-portal-wlr; no extraPortals entry needed.
      enable = true;
      # OBS requires an explicit output chooser for PipeWire screen capture.
      settings.screencast = {
        chooser_type = "simple";
        chooser_cmd = "${pkgs.slurp}/bin/slurp -f 'Monitor: %o' -or";
      };
    };
  };

  services.dbus.enable = true;
  services.power-profiles-daemon.enable = true;
  # Enable the Trash backend used by Nautilus.
  services.gvfs.enable = true;

  # Let Gammastep determine sunrise and sunset from the current location.
  services.geoclue2 = {
    enable = true;
    appConfig.gammastep = {
      isAllowed = true;
      isSystem = false;
    };
  };

  # Enable Flatpak applications and configure Flathub system-wide.
  services.flatpak.enable = true;
  systemd.services.flatpak-setup = {
    description = "Configure the Flathub Flatpak remote";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ pkgs.flatpak ];
    serviceConfig.Type = "oneshot";
    script = ''
      flatpak remote-add --system --if-not-exists \
        flathub https://flathub.org/repo/flathub.flatpakrepo
    '';
  };

  # Enable the gnome-keyring secrets vault.
  # Will be exposed through DBus to programs willing to store secrets.
  services.gnome.gnome-keyring.enable = true;

  programs.dconf = {
    enable = true;
    profiles.user.databases = [
      {
        settings."org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          gtk-theme = "adw-gtk3-dark";
          icon-theme = "Papirus-Dark";
          cursor-theme = "Bibata-Modern-Classic";
          cursor-size = lib.gvariant.mkInt32 24;
          font-name = "Sans 10";
        };
      }
    ];
  };

  virtualisation.docker.enable = true;
  virtualisation.docker.enableOnBoot = false;
  # Start Docker manually; docker.service will also start its required socket.
  systemd.sockets.docker.wantedBy = lib.mkForce [ ];
  virtualisation.libvirtd.enable = true;
  # prevent to start VMs automatically on host boot
  virtualisation.libvirtd.onBoot = "ignore";
  programs.virt-manager.enable = true;

  # Provide one graphical authentication agent after Sway imports its session environment.
  systemd.user.services.polkit-gnome = {
    description = "GNOME Polkit authentication agent";
    wantedBy = [ "sway-session.target" ];
    after = [ "sway-session.target" ];
    partOf = [ "sway-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  # Keep the clipboard picker resident so hotkey activation only presents its existing process.
  systemd.user.services.clipboard-picker = {
    description = "Resident GTK clipboard picker";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${clipboardPicker}/bin/clipboard-picker --gapplication-service";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  # Keep Handy ready for Sway's on-demand transcription shortcut.
  systemd.user.services.handy = {
    description = "Handy offline speech-to-text";
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    path = [ pkgs.wtype ];
    serviceConfig = {
      ExecStart = "${pkgs.handy}/bin/handy --start-hidden";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  # Rotate wallpapers while the graphical session is active.
  systemd.user.services.wallpaper-rotate = {
    description = "Select the next desktop wallpaper";
    after = [ "graphical-session.target" ];
    path = with pkgs; [
      coreutils
      file
      findutils
      procps
      sway
      systemd
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash %h/.config/sway/scripts/wallpaper.sh";
    };
  };

  systemd.user.timers.wallpaper-rotate = {
    description = "Rotate the desktop wallpaper every 30 minutes";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    timerConfig = {
      OnActiveSec = "30m";
      OnUnitActiveSec = "30m";
      Unit = "wallpaper-rotate.service";
    };
  };

  # Keep video wallpaper playback under systemd supervision.
  systemd.user.services.wallpaper-video = {
    description = "Video desktop wallpaper";
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = ''${pkgs.mpvpaper}/bin/mpvpaper -o "hwdec=vaapi no-audio loop" "*" %h/.local/state/wallpaper/current-video'';
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  environment.etc."wayvnc/config".text = ''
    enable_auth=true
    enable_pam=true
  '';

  # Waybar starts and stops this service on demand.
  systemd.user.services.wayvnc = {
    description = "WayVNC remote desktop server";
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    environment.WAYLAND_DISPLAY = "wayland-1";
    serviceConfig = {
      # Port 5900 is reserved by libvirt/QEMU's local VNC display.
      ExecStart = "${pkgs.wayvnc}/bin/wayvnc -C /etc/wayvnc/config -Ldebug 0.0.0.0 5999";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  environment.systemPackages = with pkgs; [
    clipboardPicker
    pamixer
    # available theme config file are inside
    # /run/current-system/sw/share/sddm/themes/sddm-astronaut-theme/Themes
    (sddm-astronaut.overrideAttrs (oldAttrs: {
      postInstall = (oldAttrs.postInstall or "") + ''
        substituteInPlace $out/share/sddm/themes/sddm-astronaut-theme/metadata.desktop \
          --replace "ConfigFile=Themes/astronaut.conf" "ConfigFile=Themes/pixel_sakura.conf"
      '';
    }))
    jq
    file # detect image and video wallpaper types
    ffmpeg # re-encode videos
    bc # required for eww/net.sh calculations
    nixpkgs-fmt
    (symlinkJoin {
      name = "qtdeclarative-with-quickshell-imports";
      paths = [ kdePackages.qtdeclarative ]; # qmlformat for Quickshell QML files
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        # qmlls requires -E to read QML_IMPORT_PATH from the environment.
        wrapProgram $out/bin/qmlls \
          --add-flags "-E" \
          --prefix QML_IMPORT_PATH : ${kdePackages.qtdeclarative}/lib/qt-6/qml:${quickshell}/lib/qt-6/qml:${kdePackages.qtmultimedia}/lib/qt-6/qml \
          --prefix QML2_IMPORT_PATH : ${kdePackages.qtdeclarative}/lib/qt-6/qml:${quickshell}/lib/qt-6/qml:${kdePackages.qtmultimedia}/lib/qt-6/qml
      '';
    })
    wget
    vim-full # Includes the graphical version, GVim.
    rofi
    rofimoji
    wayvnc # enable remote control
    pavucontrol
    killall
    ripgrep
    just # Command runner for justfiles.
    mutagen
    aspell
    aspellDicts.en
    aspellDicts.es
    hunspell
    hunspellDicts.en_US
    tree-sitter
    fzf
    shfmt
    shellcheck
    (nautilus.overrideAttrs (old: {
      # Include media codecs in Nautilus's wrapper for Properties inspection.
      buildInputs = old.buildInputs ++ (with gst_all_1; [
        gst-plugins-good
        gst-plugins-bad
        gst-plugins-ugly
        gst-libav
      ]);
    }))
    sushi # allow show previews in nautilus when pressing space
    ncdu # Terminal disk usage analyzer.
    tectonic
    wayland
    # Quickshell needs Qt Multimedia's QML module and plugins for video previews;
    # SDDM's extraPackages do not expose them to the Quickshell process.
    (symlinkJoin {
      name = "quickshell-with-multimedia";
      paths = [ quickshell ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/qs \
          --prefix QML_IMPORT_PATH : ${kdePackages.qtmultimedia}/lib/qt-6/qml \
          --prefix QML2_IMPORT_PATH : ${kdePackages.qtmultimedia}/lib/qt-6/qml \
          --prefix QT_PLUGIN_PATH : ${kdePackages.qtmultimedia}/lib/qt-6/plugins
      '';
    })
    wlogout
    wl-clipboard
    xdg-utils # open URLs with their default Linux application
    wtype # sends paste shortcuts for the Sway clipboard menu
    handy # offline speech-to-text input
    glib
    adw-gtk3
    bibata-cursors
    papirus-icon-theme
    nwg-look
    networkmanagerapplet
    qrencode # generate scannable Wi-Fi credentials
    eww
    mpvpaper # for live wallpapers
    nerdfetch
    fastfetch
    woomer # screen magnification tool
    wlrctl # scroll and click from Sway's keyboard pointer mode
    playerctl # to know what song is being played
    # image annotation tool
    (swappy.overrideAttrs (oldAttrs: {
      patches = (oldAttrs.patches or [ ]) ++ [ ./patches/swappy-compact-toolbar.patch ];
    }))
    grim
    slurp
    imagemagick # Pixel color picking from screenshots.
    tesseract # Region OCR to clipboard (English recognition).
    zbar # Decode QR codes from selected screen regions.
    wf-recorder # screen and region recording from the Quickshell capture toolbar
    cliphist
    telegram-desktop
    firefox
    helium.packages.${pkgs.stdenv.hostPlatform.system}.default
    brave
    alacritty
    tmux
    emacs31-gtk3
    localsend
    python3 # run the Nautilus LocalSend action
    mise
    bat
    eza
    unzip
    git
    delta
    gtk3
    file-roller
    zathura
    (haru.packages.${pkgs.stdenv.hostPlatform.system}.default)
    qimgv
    mpv
    gnumake
    gcc
    cmake
    libtool
    libvterm
    clang-tools
    ruff
    pyright
    zig
    zls
    swayosd # volume and brightness on-screen indicators
    nixd
    biome
    brightnessctl
    gammastep # adjust screen color temperature based on sunrise and sunset
    libnotify
    swaynotificationcenter # D-Bus activates swaync.service; no Sway exec needed
    spotify
    tree
    btop
    htop
    mission-center
    obs-studio
    go
    gopls # LSP server
    gotools # includes goimports
    autotiling
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = { #   enable = true; #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  # Enable tailscale
  services.tailscale.enable = true;

  networking.firewall = {
    enable = true;
    # Keep Tailscale exit nodes working with reverse-path filtering enabled.
    checkReversePath = "loose";
    # LocalSend uses TCP for transfers and UDP for device discovery.
    allowedTCPPorts = [ 53317 ];
    # Allow direct Tailscale peer connections and LocalSend discovery.
    allowedUDPPorts = [ config.services.tailscale.port 53317 ];
    # WayVNC listens globally but is reachable only through Tailscale.
    interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 5999 ];
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?
}
