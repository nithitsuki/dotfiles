# Installed packages and fonts, including the electronics/embedded toolchain.
{ metrolist }:
{ pkgs, ... }:
let
  # OpenCode Dev — the Rune-based preview desktop app ("OpenCode Dev").
  # nixpkgs only ships the stable `opencode-desktop`, so wrap the official dev
  # AppImage and install its desktop entry + icons alongside it.
  #
  # To bump: read the linux-x64-appimage URL + sha256 from
  #   https://opencode.ai/update/api/dev/desktop/opencode
  # update `version` and `hash` below, then rebuild.
  opencodeDev =
    let
      version = "0.0.0-dev-1461";
      src = pkgs.fetchurl {
        url = "https://opencode.ai/files/bin/${version}/opencode-desktop-linux-x86_64.AppImage";
        hash = "sha256-u9U6cWkkR9zPV18H6GyVAFwZt5W+DtCBrpPEohO361c=";
      };
      app = pkgs.appimageTools.wrapType2 {
        pname = "opencode-dev";
        inherit version src;
      };
      extracted = pkgs.appimageTools.extract {
        pname = "opencode-dev";
        inherit version src;
      };
    in
    pkgs.symlinkJoin {
      name = "opencode-dev-${version}";
      paths = [
        app
        (pkgs.runCommand "opencode-dev-desktop-entry" { } ''
          mkdir -p $out/share/applications $out/share/icons
          cp ${extracted}/usr/share/applications/ai.opencode.desktop.dev.desktop $out/share/applications/
          cp -r ${extracted}/usr/share/icons/hicolor $out/share/icons
        '')
      ];
    };
in
{
  environment.systemPackages = with pkgs; [
    # Browsers, office and media
    chromium libreoffice vlc krita

    # KDE applications
    kdePackages.dolphin kdePackages.konsole kdePackages.kate kdePackages.ark
    kdePackages.spectacle kdePackages.gwenview kdePackages.okular

    # CLI utilities
    git gh gnupg pinentry-qt curl wget btop dysk fastfetch ripgrep fd fzf
    unzip p7zip pciutils usbutils lsd htop

    # Development toolchains
    python3 nodejs android-tools
    uv bun rustc cargo rustfmt clippy typst

    # Shell
    zsh-syntax-highlighting zsh-autosuggestions

    # Desktop and system tools
    gparted util-linux keepassxc syncthing qbittorrent kitty stow lf
    nextcloud-client
    proton-vpn

    # OpenCode
    opencode opencode-desktop opencodeDev

    # Hardware monitoring and graphics
    mangohud vulkan-tools libva-utils lm_sensors

    # Music
    metrolist.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Emacs and build helpers
    emacs-pgtk aspell aspellDicts.en gcc gnumake nerd-fonts.jetbrains-mono

    # Electronics: PCB design, simulation, 3D enclosures and embedded development.
    # KiCad includes symbol/footprint libraries, the 3D viewer + 3D models, and
    # GerbView for inspecting fab outputs.
    kicad
    librepcb
    horizon-eda
    ngspice
    qucs-s
    freecad
    openscad
    platformio
    arduino-cli
    gcc-arm-embedded
    openocd
    probe-rs-tools
    avrdude
    dfu-util
    esptool
    picocom
    tio
  ];

  fonts.packages = with pkgs; [
    # Microsoft Windows fonts (Arial, Times New Roman, Calibri, Consolas, ...)
    corefonts
    vista-fonts

    # Open-source fonts
    noto-fonts noto-fonts-cjk-sans noto-fonts-cjk-serif noto-fonts-color-emoji
    dejavu_fonts liberation_ttf symbola
  ];
}
