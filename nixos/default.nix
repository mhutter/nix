{
  config,
  pkgs,
  secrets,
  username,
  ...
}:

let
  homeDir = config.users.users.${username}.home;
  configDir = ".config/nix";
  configPath = "${homeDir}/${configDir}";

in
{
  imports = [
    ./modules/docker.nix
    ./modules/steam.nix
  ];

  boot.loader.systemd-boot = {
    # Use the systemd-boot EFI boot loader.
    enable = true;
    consoleMode = "max";
    # Only keep 10 generations
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  networking.networkmanager.enable = true;
  programs.nm-applet.enable = true;

  time.timeZone = "Europe/Zurich";
  i18n.defaultLocale = "en_US.UTF-8";

  # Enable the X11 windowing system.
  services.xserver = {
    enable = true;
    desktopManager.xterm.enable = false;
    windowManager.i3.enable = true;
    excludePackages = with pkgs; [
      xterm
    ];
    xkb.layout = "us";
  };
  services.displayManager.defaultSession = "none+i3";

  # Disable middle mouse button emulation when pressing left+right buttons simultaneously.
  services.libinput.mouse.middleEmulation = false;

  # Workaroud for Shokz sending shutdown signals
  services.logind.settings.Login.HandlePowerKey = "ignore";

  # The Shokz headset adjusts its own volume in hardware, but also sends
  # XF86Audio* keys, which i3 would apply to the default sink as well.
  services.xserver.inputClassSections = [
    ''
      Identifier "Ignore Shokz media keys"
      MatchProduct "Shokz"
      Option "Ignore" "on"
    ''
  ];

  # Enable sound.
  # hardware.pulseaudio.enable = true;
  # OR
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;

  # Graphics
  hardware.graphics.enable = true;

  security.sudo.enable = false;
  security.sudo-rs = {
    enable = true;
    # Some helpers (like switching power modes) require `sudo` but cannot
    # prompt for a password.
    wheelNeedsPassword = false;
  };

  security.pki.certificates = secrets.customCACertificates;
  # Ensure i3lock can unlock the system again
  # c.f. https://github.com/NixOS/nixpkgs/issues/401891
  security.pam.services.i3lock.enable = true;

  users.mutableUsers = false;
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel" # Enable ‘sudo’ for the user.
      "networkmanager" # Allow management of network settings
    ];
    shell = pkgs.zsh;
    initialHashedPassword = secrets.user.hashedPassword;
  };
  home-manager = {
    extraSpecialArgs = {
      inherit username secrets;
    };
    useGlobalPkgs = true;
    useUserPackages = true;
  };

  programs.zsh.enable = true;

  # wrap and install comma
  programs.nix-index-database.comma.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    # Bare minimum
    git
    vim

    # Applications
    alacritty
    local.brave-origin
    obsidian
    shutter
    spotify
    telegram-desktop
    thunar
    vlc

    # CLI tools
    alsa-utils
    claude-code
    curl
    dig
    dive
    entr
    fd
    file
    github-cli
    gnumake
    go-jsonnet
    icdiff
    jq
    just
    ncdu
    openssl
    prettier
    pwgen
    shellcheck
    xclip
    xh
    yamllint
    yq-go
    zip
    unzip
  ];

  # Fonts
  fonts.packages = with pkgs; [
    font-awesome
    nerd-fonts.dejavu-sans-mono
    nerd-fonts.fira-code
    noto-fonts-cjk-sans # render asian text (chinese/japanese etc)
  ];

  programs.nh = {
    enable = true;
    flake = "~/.config/nix";
  };

  nix = {
    gc = {
      automatic = true;
      options = "--delete-older-than 30d";
      dates = "weekly";
    };
    settings = {
      auto-optimise-store = true;

      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ username ];
      substituters = [
        "https://cache.mhnet.app"
      ];
      trusted-public-keys = [
        "cache.mhnet.app-1:gWRYoyxv4XPxFPfVDgjCi4GkdNVC7oJiwDhAuNqvTjw="
      ];
      # Don't remember cache misses for long; our cache often catches up shortly after input bumps
      narinfo-cache-negative-ttl = 60;
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable Tailscale
  services.tailscale = {
    enable = true;
    openFirewall = true; # UDP 41641, for direct instead of relayed connections
    useRoutingFeatures = "client"; # loosens reverse path filtering, needed for exit nodes
  };

  # Some stuff required for desktop environments
  services.gnome.gnome-keyring.enable = true;
  programs.dconf.enable = true;

  services.fwupd.enable = true;

  # Disable unused features
  services.speechd.enable = false;
  programs.nano.enable = false;

  networking.firewall = {
    enable = true;
    # The tailnet only contains our own machines, so trust it wholesale. This is
    # what makes SSH over Tailscale reachable.
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
  };

  # Link NixOS configuration
  environment.etc."nixos".source = configPath;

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
  system.stateVersion = "24.05"; # Did you read the comment?
}
