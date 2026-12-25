# Host-level settings: locale, users, networking, security, Nix and services.
{ config, lib, pkgs, ... }:
let
  cfg = config.dotfiles;
  user = cfg.username;
in
{
  options.dotfiles = {
    username = lib.mkOption {
      type = lib.types.str;
      example = "alice";
      description = "Primary desktop user account created by the shared NixOS configuration.";
    };

    homeDirectory = lib.mkOption {
      type = lib.types.str;
      default = "/home/${config.dotfiles.username}";
      defaultText = lib.literalExpression ''"/home/" + config.dotfiles.username'';
      description = "Home directory for the primary user.";
    };

    initialPassword = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional initial password for the primary user. Set this only in a local host file, never in the public repo.";
    };

    linger = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to enable systemd linger for the primary user.";
    };

    passwordlessSudo = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether the primary user may run sudo without a password.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = "Asia/Kolkata";
      description = "System time zone.";
    };

    enableSyncthing = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable the Syncthing user service.";
    };
  };

  config = {
    time.timeZone = cfg.timeZone;
    i18n.defaultLocale = "en_US.UTF-8";
    # Keep US English broadly, but use British time formatting (24-hour clock)
    # system-wide, including SDDM, TTYs, and KDE.
    i18n.extraLocaleSettings.LC_TIME = "en_GB.UTF-8";
    console.keyMap = "us";
    # Keep man pages, but skip the expensive NixOS HTML manual, options JSON,
    # package doc/ and info/ outputs. Saves ~1 GB of closure and eval time.
    documentation.nixos.enable = false;
    documentation.doc.enable = false;
    documentation.info.enable = false;

    # Plasma 6 pulls in polkit but does not enable the setuid pkexec wrapper
    # (GNOME/Budgie/COSMIC do). Without it, privilege-escalating GUI apps such
    # as gparted fail with "pkexec must be setuid root".
    security.polkit.enablePkexecWrapper = true;

    security.sudo.wheelNeedsPassword = true;
    security.sudo.extraRules = lib.mkIf cfg.passwordlessSudo [
      {
        users = [ user ];
        commands = [ { command = "ALL"; options = [ "NOPASSWD" ]; } ];
      }
    ];

    nix.settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
    };
    nix.gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 2d";
    };
    # Weekly hardlink dedupe pass over the store (auto-optimise-store also
    # dedupes new paths as they are added).
    nix.optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };
    nixpkgs.config.allowUnfree = true;

    users.users.${user} = {
      isNormalUser = true;
      home = cfg.homeDirectory;
      linger = cfg.linger;
      extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" "uinput" "render" ];
      shell = pkgs.zsh;
    } // lib.optionalAttrs (cfg.initialPassword != null) {
      initialPassword = cfg.initialPassword;
    };

    networking.networkmanager = {
      enable = true;
      wifi.backend = "wpa_supplicant";
      # Proton VPN uses its own NetworkManager plugin (nm-protun). Registering it
      # here also installs its D-Bus policy and system service definitions.
      plugins = [ pkgs.python3Packages.proton-vpn-api-core ];
    };
    networking.firewall.enable = true;

    # mDNS/DNS-SD: advertise the host and resolve .local names on the LAN.
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
        publish-workstation = true;
      };
    };

    # SSH server: key-only auth.
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };

    # Tailscale mesh VPN (run `sudo tailscale up` once to authenticate).
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "client";
    };

    # CUPS + cups-browsed: discovers network/wireless printers over mDNS.
    services.printing = {
      enable = true;
      browsing = true;
    };

    services.syncthing = lib.mkIf cfg.enableSyncthing {
      enable = true;
      user = user;
      # Default /var/lib/syncthing isn't writable by the user service.
      dataDir = "${cfg.homeDirectory}/.local/share/syncthing";
    };

    # Emacs daemon (Doom): starts automatically with the Plasma graphical
    # session, so emacsclient can open GUI frames without a delay.
    services.emacs = {
      enable = true;
      package = pkgs.emacs-pgtk;
      startWithGraphical = true;
    };

    services.fstrim.enable = true;
    zramSwap.enable = true;
    hardware.bluetooth.enable = true;
    hardware.enableRedistributableFirmware = true;
    hardware.enableAllFirmware = true;
    hardware.graphics.enable = true;
  };
}
