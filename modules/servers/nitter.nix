{ den, ... }:
let
  secretsFile = ../../secrets/rpi5/nitter.yaml;
  hasSecrets = builtins.pathExists secretsFile;
in
{
  den.aspects.nitter = {
    includes = [
      den.aspects.selfhost
      den.aspects.sops
    ];

    nixos =
      { config, lib, ... }:
      let
        cfg = config.selfhost;
        host = "nitter.${cfg.domain}";
      in
      {
        selfhost.vhosts.nitter.port = 8083;

        sops.secrets = lib.mkIf hasSecrets {
          nitter-sessions = {
            sopsFile = secretsFile;
            restartUnits = [ "nitter.service" ];
          };
        };
        systemd.services.nitter.serviceConfig.LoadCredential = lib.mkIf hasSecrets [
          "sessions.jsonl:${config.sops.secrets.nitter-sessions.path}"
        ];

        services.nitter = {
          enable = true;
          sessionsFile =
            if hasSecrets then
              "/run/credentials/nitter.service/sessions.jsonl"
            else
              "/var/lib/private/nitter/sessions.jsonl";

          server = {
            address = "127.0.0.1";
            port = 8083;
            hostname = host;
            title = "nitter";
            https = true;
            httpMaxConnections = 100;
          };

          cache = {
            listMinutes = 240;
            rssMinutes = 10;
          };

          config = {
            base64Media = false;
            enableDebug = false;
            enableRSS = true;
            tokenCount = 10;
            proxy = "";
            proxyAuth = "";
          };

          preferences = {
            theme = "Nitter";
            replaceTwitter = host;
            replaceYouTube = "";
            replaceReddit = "";
            hideBanner = false;
            hidePins = false;
            hideReplies = false;
            hideTweetStats = false;
            stickyProfile = true;
            bidiSupport = false;
            infiniteScroll = false;
            autoplayGifs = true;
            mp4Playback = true;
            hlsPlayback = false;
            muteVideos = false;
            proxyVideos = true;
            squareAvatars = false;
          };
        };
      };
  };
}
