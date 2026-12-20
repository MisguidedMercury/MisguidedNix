# UpaAOD: Denial's pixel-art virtual pet (always-on display + desktop app).
# https://github.com/denialwm/upaaod
{
  lib,
  rustPlatform,
  python3,
  makeWrapper,
  libpulseaudio,
  alsa-lib,
  src,
}:

rustPlatform.buildRustPackage {
  pname = "upaaod";
  version = "0.1.0-unstable";
  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  nativeBuildInputs = [
    python3 # build.rs converts the PNG assets with Python's standard library
    makeWrapper
  ];

  # Audio libraries are dlopen()ed, so they go on the library path.
  postInstall = ''
    install -Dm644 org.denialwm.UpaAOD.desktop -t $out/share/applications
    install -Dm644 org.denialwm.UpaAOD.png -t $out/share/icons/hicolor/512x512/apps
    install -Dm644 packaging/upaaod.service -t $out/lib/systemd/user
    substituteInPlace $out/lib/systemd/user/upaaod.service \
      --replace-fail /usr/bin/upaaod $out/bin/upaaod
    for bin in $out/bin/*; do
      wrapProgram "$bin" --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          libpulseaudio
          alsa-lib
        ]
      }
    done
  '';

  doCheck = false;

  meta = {
    description = "Cozy pixel-art virtual pet for Denial's always-on display and desktop";
    homepage = "https://github.com/denialwm/upaaod";
    license = lib.licenses.gpl3Plus;
    mainProgram = "upaaod";
    platforms = lib.platforms.linux;
  };
}
