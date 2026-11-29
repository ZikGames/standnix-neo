{ inputs, ... }:
{
  flake-file.inputs.spicetify-nix.url = "github:Gerg-L/spicetify-nix";

  den.aspects.spotify.nixos = { pkgs, ... }: {
    imports = [ inputs.spicetify-nix.nixosModules.default ];

    programs.spicetify =
      let
        spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        enable = true;
        enabledExtensions = with spicePkgs.extensions; [
          adblock
          adblockify
          hidePodcasts
          shuffle
          lastfm
          aiBandBlocker
          copyLyrics
          skipStats
        ];
        theme = spicePkgs.themes.text;
      };

    # Spotify Connect discovery: phones and other players on the LAN talk to
    # this machine on 57621. Opening it here keeps the port off hosts that do
    # not run Spotify (the gateway would expose it to the uplink).
    networking.firewall.allowedTCPPorts = [ 57621 ];
  };
}
