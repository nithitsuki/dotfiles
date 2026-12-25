# Official prebuilt Hex release for Linux, wrapped with the runtime libraries
# Hex expects. Avoids rebuilding the Hex Rust workspace from source.
#
# To bump stable: follow the redirect chain from
#   https://anoma.ly/hex/download/linux-x64-deb
# and update version / URL hash / package hash below.
{ pkgs, ... }:
let
  alsaPlugins = pkgs.symlinkJoin {
    name = "hex-alsa-plugins";
    paths = [
      "${pkgs.pipewire}/lib/alsa-lib"
      "${pkgs.alsa-plugins}/lib/alsa-lib"
    ];
  };

  runtimePackages = with pkgs; [
    curl
    wl-clipboard
    wtype
    ffmpeg-headless
  ];

  runtimeLibraries = with pkgs; [
    openssl
    vulkan-loader
    openblas
    alsa-lib
    wayland
    libxkbcommon
    fontconfig
    libxcb
    libx11
    libxcursor
    libxi
    pipewire
    libva
  ];
in
pkgs.stdenvNoCC.mkDerivation rec {
  pname = "hex";
  version = "3.9.1";

  src = pkgs.fetchurl {
    url = "https://anoma.ly/release/hex/files/5efbdb767a7fab0c07316f09d6379ee8f064ff2b62a8f57d1e6fdda9e1f73b09/hex.deb";
    hash = "sha256-Xvvbdnp/qwwHMW8J1jee6PBk/ytiqPV9Hm/dqeH3Owk=";
  };

  nativeBuildInputs = [ pkgs.dpkg pkgs.makeWrapper ];
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    dpkg-deb -x $src deb
    install -Dm755 deb/usr/bin/hex $out/libexec/hex

    makeWrapper $out/libexec/hex $out/bin/hex \
      --prefix PATH : ${pkgs.lib.makeBinPath runtimePackages} \
      --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath runtimeLibraries} \
      --set ALSA_PLUGIN_DIR ${alsaPlugins}

    install -d $out/share/applications $out/share/icons
    cp deb/usr/share/applications/anomaly.hex.desktop $out/share/applications/
    substituteInPlace $out/share/applications/anomaly.hex.desktop \
      --replace-fail '/usr/bin/hex' "$out/bin/hex"
    cp -r deb/usr/share/icons/hicolor $out/share/icons/

    if [ -d deb/usr/share/licenses/hex ]; then
      mkdir -p $out/share/licenses
      cp -r deb/usr/share/licenses/hex $out/share/licenses/
    fi
    runHook postInstall
  '';

  meta = with pkgs.lib; {
    description = "Local-first voice dictation (Linux beta)";
    homepage = "https://anoma.ly/hex/";
    license = licenses.mit;
    mainProgram = "hex";
    platforms = platforms.linux;
  };
}
