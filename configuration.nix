# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, ... }:

let
  # Phoenix plays videos and GIFs through GStreamer
  gstPackages = with pkgs.gst_all_1; [
    gstreamer
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-libav # H.264 and AAC
  ];

  # The nixpkgs build of Discord always starts Electron and has its updater
  # disabled, which also hides the switch to Phoenix. This keeps its icon and
  # desktop entry, but starts the Phoenix client installed in ~/.config/discord.
  # Falls back to Electron when Phoenix is missing.
  discordLauncher = pkgs.writeShellScript "discord-launcher" ''
    root="$HOME/.config/discord"

    # Version selected by Discord's own updater
    version=$(sed -n 's/^next = "\(.*\)"$/\1/p' "$root/install-state/phoenix.toml" 2>/dev/null)
    phoenix="$root/phoenix-$version/bin/discord-phoenix"

    # Otherwise, the most recent version on disk
    if [ ! -x "$phoenix" ]; then
      phoenix=$(ls -d "$root"/phoenix-*/bin/discord-phoenix 2>/dev/null | sort -V | tail -n 1)
    fi

    # The desktop entry passes "--url --" even when there is no link to open
    if [ "$*" = "--url --" ]; then
      set --
    fi

    if [ -x "$phoenix" ]; then
      # GStreamer has no default plugin folder on NixOS
      export GST_PLUGIN_SYSTEM_PATH_1_0="${pkgs.lib.makeSearchPathOutput "out" "lib/gstreamer-1.0" gstPackages}"
      exec "$phoenix" "$@"
    fi
    exec ${pkgs.discord}/bin/Discord "$@"
  '';

  discordPhoenix = pkgs.symlinkJoin {
    name = "discord-phoenix";
    paths = [ pkgs.discord ];
    postBuild = ''
      rm -f $out/bin/discord $out/bin/Discord
      ln -s ${discordLauncher} $out/bin/discord
      ln -s ${discordLauncher} $out/bin/Discord
    '';
  };
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "dkdwn"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    libxkbcommon
    libxcb
    xorg.libX11
    xorg.libXcomposite
    xorg.libXdamage
    xorg.libXext
    xorg.libXfixes
    xorg.libXrandr
    libGL
    mesa
    libgbm
    glib
    atk
    at-spi2-atk
    at-spi2-core
    cairo
    pango
    nspr
    nss
    expat
    alsa-lib
    dbus
    cups
    udev
    stdenv.cc.cc.lib
    pkg-config
    fontconfig
    freetype
    wayland
    wayland-protocols
    libnotify
    gtk3
    glib
    # Loaded at runtime by Discord Phoenix
    libpulseaudio # Its media engine does not start without it
    pipewire # Screen sharing
    libva # Hardware video decoding
    vulkan-loader
  ] ++ gstPackages;
  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Paris";

  # Select internationalisation properties.
  i18n.defaultLocale = "fr_FR.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "fr_FR.UTF-8";
    LC_IDENTIFICATION = "fr_FR.UTF-8";
    LC_MEASUREMENT = "fr_FR.UTF-8";
    LC_MONETARY = "fr_FR.UTF-8";
    LC_NAME = "fr_FR.UTF-8";
    LC_NUMERIC = "fr_FR.UTF-8";
    LC_PAPER = "fr_FR.UTF-8";
    LC_TELEPHONE = "fr_FR.UTF-8";
    LC_TIME = "fr_FR.UTF-8";
  };

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  # services.xserver.enable = true;
  services.xserver.enable = true;
  services.xserver.displayManager.lightdm.enable = true;

  programs.hyprland.enable = true;
  services.displayManager.defaultSession = "hyprland"; # Wayland

  # Lets hyprlock check the password on unlock
  security.pam.services.hyprlock = { };

  # Previously enabled by Plasma
  services.upower.enable = true; # Battery info in quickshell
  services.power-profiles-daemon.enable = true;
  services.udisks2.enable = true; # Mount drives from dolphin
  fonts.packages = [ pkgs.noto-fonts ]; # Used by hyprlock

  # Stores browser keys and passwords, unlocked at login
  services.gnome.gnome-keyring.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "fr";
    variant = "azerty";
  };

  # Configure console keymap
  console.keyMap = "fr";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."lucas" = {
    isNormalUser = true;
    description = "Lucas";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
      kdePackages.kate
    #  thunderbird
    ];
  };

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    neovim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    curl
    git
    github-cli
    fastfetch
    rustup
    cargo
    gcc
    ruby
    kitty
    tmux
    lua
    zsh
    starship
    go
    emacs
    brave-origin
    discordPhoenix # Defined at the top of this file
    spotify
    pkg-config
    clang
    zed-editor
    pipewire
    libpulseaudio
    libcamera
    rofi
    i3status
    wl-clipboard
    grim
    swaynotificationcenter
    gnumake
    nodejs
    yarn
    hyprlock
    hypridle
    awww
    quickshell
    kdePackages.dolphin
    brightnessctl # Brightness keys
    pulseaudio # Only for pactl (volume keys), pipewire stays the sound server
    playerctl
    hyprshot
  ];

  programs.zsh.enable = true;
  
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; # Did you read the comment?

}
