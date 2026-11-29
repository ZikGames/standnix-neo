{
  lib,
  rustPlatform,
  fetchFromGitea,
  pkg-config,
  openssl,
  libpq,
}:
rustPlatform.buildRustPackage {
  pname = "skylib-backend";
  version = "0-unstable-2026-10-14";

  src = fetchFromGitea {
    domain = "codeberg.org";
    owner = "bg443";
    repo = "skylib-backend";
    rev = "ced2b8ba307384f1aee74ce135a67b1d9bca84b6";
    hash = lib.fakeHash;
  };

  cargoHash = lib.fakeHash;

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    openssl
    libpq
  ];

  postInstall = ''
    mkdir -p $out/share/skylib-backend
    cp -r templates static migrations $out/share/skylib-backend/
    cp config.toml $out/share/skylib-backend/config.example.toml
  '';

  meta = {
    description = "Backend and static frontend for Skylib, an alternative Bluesky frontend";
    homepage = "https://codeberg.org/bg443/skylib-backend";
    license = lib.licenses.gpl3Plus;
    mainProgram = "skylib-backend";
  };
}
