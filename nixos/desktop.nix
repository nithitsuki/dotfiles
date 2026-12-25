# Desktop session, input, environment and user-facing programs.
{ pkgs, ... }:
{
  # Default browser: Firefox (Chromium otherwise wins the fallback ordering).
  xdg.mime.defaultApplications = {
    "text/html" = "firefox.desktop";
    "application/xhtml+xml" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "x-scheme-handler/ftp" = "firefox.desktop";
  };

  services.xserver.enable = true;
  services.xserver.xkb.layout = "us";
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  services.desktopManager.plasma6.enable = true;
  services.libinput.enable = true;

  # Remap Caps Lock to Ctrl at the evdev level, so it works in X11, Wayland
  # (KDE Plasma) and the TTYs alike.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main = {
        capslock = "leftcontrol";
      };
    };
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  # Ctrl+Alt+Enter global shortcut launches kitty (KWin script calls this unit).
  systemd.user.services.kitty-launch = {
    description = "Launch kitty";
    # Let kitty inherit the user session PATH instead of the minimal systemd
    # default PATH; otherwise shells inside the new window lose lsd,
    # emacsclient, wrappers, and aliases like `ls` and `e` stop working.
    enableDefaultPath = false;
    serviceConfig = {
      Type = "oneshot";
      # --detach forks kitty out of the oneshot process; keep that child alive
      # after the main process exits (systemd would otherwise kill the cgroup).
      ExecStart = "${pkgs.kitty}/bin/kitty --single-instance --detach";
      KillMode = "process";
    };
  };

  # Ctrl+Alt+E (KWin script) starts this to open a new GUI frame via the
  # already-running Emacs daemon.
  systemd.user.services.emacs-client = {
    description = "Open a new Emacs GUI frame";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.emacs-pgtk}/bin/emacsclient --alternate-editor= --create-frame --no-wait";
      KillMode = "process";
    };
  };

  # Run Wayland-native Electron apps under Plasma Wayland.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # gpg-agent for GPG keys / git commit signing; pinentry-qt matches Plasma.
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-qt;
  };

  # Let unpatched, non-Nix binaries run.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      alsa-lib libxcb libXau libXdmcp libxkbcommon
      libx11 libxcursor libxi libxrandr
      wayland vulkan-loader pipewire libva
      fontconfig freetype dbus glib nss nspr at-spi2-atk
    ];
  };

  # Hex local voice dictation (flake input: github:anomalyco/hex).
  programs.hex.enable = true;

  programs.zsh.enable = true;
  programs.firefox.enable = true;
  # Drop nano and make neovim the default editor.
  programs.nano.enable = false;
  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };
  programs.steam.enable = true;
  programs.gamescope.enable = true;
}
