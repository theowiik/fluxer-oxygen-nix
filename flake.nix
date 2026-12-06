{
  description = "Fluxer Oxygen Canary (native Flutter desktop client), wrapped from the official Linux canary feed";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      pname = "fluxer-oxygen-canary";
      version = "2026.12.100-canary.3118";

      # Velopack full package from https://pkgs.fluxer.com/oxygen/canary/linux/x64/releases.canary.json
      nupkg = pkgs.fetchurl {
        url = "https://pkgs.fluxer.com/oxygen/canary/linux/x64/com.fluxer.oxygen.canary-${version}-canary-full.nupkg";
        hash = "sha256-E4Xd5/Wv/41e1mDMy7JmELTEIeATKyyxgVu7gofVoQ8=";
      };

      src = pkgs.runCommand "${pname}-${version}.AppImage" { nativeBuildInputs = [ pkgs.unzip ]; } ''
        unzip -p ${nupkg} lib/app/com.fluxer.oxygen.canary.AppImage > $out
      '';

      contents = pkgs.appimageTools.extractType2 { inherit pname version src; };

      fluxer-oxygen = pkgs.appimageTools.wrapType2 {
        inherit pname version src;

        extraPkgs =
          p: with p; [
            libsecret
            libpulseaudio
            alsa-lib
            gst_all_1.gstreamer
            gst_all_1.gst-plugins-base
            gst_all_1.gst-plugins-good
            libayatana-appindicator
            libepoxy
            libgcrypt
            libgpg-error
            libdrm
            libgbm
            systemdLibs
            wayland
            libxkbcommon
            mesa
            # WPE WebKit sandbox for the embedded web view (otherwise it falls back to the browser)
            bubblewrap
            xdg-dbus-proxy
          ];

        # Makes the app treat itself as sandboxed: it then skips writing its own .desktop file
        # (pointing at the raw store binary), the Velopack self-updater and autostart.
        #
        # Impeller on the NVIDIA EGL driver renders the UI 2x zoomed into the bottom-left corner,
        # so force Mesa and render on the other (AMD) GPU instead.
        #
        # Without the native title bar setting GTK leaves an empty, transparent strip at the top
        # (niri has prefer-no-csd), so seed that setting on first launch.
        profile = ''
          export FLATPAK_ID=com.fluxer.oxygen.canary
          export __EGL_VENDOR_LIBRARY_FILENAMES=${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json
          export __GLX_VENDOR_LIBRARY_NAME=mesa
          export DRI_PRIME=1

          prefs="''${XDG_DATA_HOME:-$HOME/.local/share}/com.fluxer.oxygen.canary/shared_preferences.json"
          if [ ! -e "$prefs" ]; then
            mkdir -p "$(dirname "$prefs")"
            echo '{"flutter.desktop_use_native_title_bar":true}' > "$prefs"
          fi
        '';

        extraInstallCommands = ''
          install -Dm444 ${contents}/com.fluxer.oxygen.canary.desktop \
            $out/share/applications/com.fluxer.oxygen.canary.desktop
          substituteInPlace $out/share/applications/com.fluxer.oxygen.canary.desktop \
            --replace-fail 'Exec=fluxer_oxygen' 'Exec=${pname}'
          install -Dm444 ${contents}/com.fluxer.oxygen.canary.png \
            $out/share/icons/hicolor/512x512/apps/com.fluxer.oxygen.canary.png
        '';
      };
    in
    {
      packages.${system}.default = fluxer-oxygen;
      apps.${system}.default = {
        type = "app";
        program = "${fluxer-oxygen}/bin/${pname}";
      };
    };
}
