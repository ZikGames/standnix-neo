{
  ...
}:
{
  # DPI bypass on the gateway: nfqws from zapret rewrites TLS ClientHello/QUIC
  # so that the DPI (TSPU) does not recognize the domain, while the server receives the full request.
  #
  # This is neither a VPN nor a proxy: traffic goes directly. It only helps where
  # the TCP connection is established but breaks at TLS/SNI. IP-based blocks
  # (Telegram ranges and the like) cannot be bypassed this way.
  #
  # Enabled on the host: den.aspects.zapret + zapret.enable = true.
  den.aspects.zapret.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.zapret;

      nft = lib.getExe' pkgs.nftables "nft";
      nfqws = "${pkgs.zapret}/bin/nfqws";

      fakeDir = "${pkgs.zapret}/usr/share/zapret/files/fake";
      tlsFake = "${fakeDir}/tls_clienthello_www_google_com.bin";
      quicFake = "${fakeDir}/quic_initial_www_google_com.bin";

      # Only domains that are actually cut by SNI: the shorter the list,
      # the less work nfqws has per packet.
      defaultHosts = [
        "youtube.com"
        "youtu.be"
        "youtube-nocookie.com"
        "googlevideo.com"
        "ytimg.com"
        "ggpht.com"
        "discord.com"
        "discord.gg"
        "discordapp.com"
        "discordapp.net"
        "discord.media"
      ];

      hosts = if cfg.hosts != [ ] then cfg.hosts else defaultHosts;
      hostlist = pkgs.writeText "zapret-hostlist.txt" (lib.concatStringsSep "\n" hosts + "\n");

      queueNum = 200;

      # The 0x40000000 mark is set by nfqws itself on generated packets,
      # so that they do not enter the queue again.
      queueRule =
        proto: dport:
        "meta mark and 0x40000000 == 0 ${proto} dport ${dport} ct original packets 1-6 queue num ${toString queueNum} bypass";

      rules = ''
        destroy table inet zapret
        table inet zapret {
          chain post {
            type filter hook postrouting priority mangle; policy accept;
            oifname "${cfg.wanInterface}" ${queueRule "tcp" "{ 80, 443 }"}
            oifname "${cfg.wanInterface}" ${queueRule "udp" "443"}
          }
          chain out {
            type filter hook output priority mangle; policy accept;
            oifname "${cfg.wanInterface}" ${queueRule "tcp" "{ 80, 443 }"}
            oifname "${cfg.wanInterface}" ${queueRule "udp" "443"}
          }
        }
      '';
      rulesFile = pkgs.writeText "zapret.nft" rules;

      # The general strategy (Flowseal): multisplit with sequence overlap
      # and a fake in the overlap. For QUIC — fake with repeats.
      nfqwsArgs = [
        "--qnum=${toString queueNum}"
        "--filter-tcp=80,443"
        "--hostlist=${hostlist}"
        "--dpi-desync=multisplit"
        "--dpi-desync-split-pos=1"
        "--dpi-desync-split-seqovl=568"
        "--dpi-desync-split-seqovl-pattern=${tlsFake}"
        "--new"
        "--filter-udp=443"
        "--hostlist=${hostlist}"
        "--dpi-desync=fake"
        "--dpi-desync-repeats=6"
        "--dpi-desync-fake-quic=${quicFake}"
      ];
    in
    {
      options.zapret = {
        wanInterface = lib.mkOption {
          type = lib.types.str;
          default = "wld0";
          description = "Interface through which the host accesses the internet.";
        };

        hosts = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = ''
            Domains for which DPI bypass is enabled. An empty list means
            the built-in set for YouTube and Discord.
          '';
        };
      };

      config = {
        boot.kernelModules = [
          "nfnetlink_queue"
          "xt_NFQUEUE"
          "xt_connbytes"
        ];

        systemd.services.zapret-fw = {
          description = "nftables: NFQUEUE for zapret";
          wantedBy = [ "multi-user.target" ];
          after = [ "local-fs.target" ];
          before = [ "zapret.service" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            CapabilityBoundingSet = [ "CAP_NET_ADMIN" ];
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            PrivateDevices = true;
          };
          script = ''
            ${nft} -c -f ${rulesFile}
            ${nft} -f ${rulesFile}
          '';
        };

        systemd.services.zapret = {
          description = "zapret: DPI bypass (nfqws)";
          wantedBy = [ "multi-user.target" ];
          after = [
            "network-online.target"
            "zapret-fw.service"
          ];
          wants = [ "network-online.target" ];
          serviceConfig = {
            Type = "simple";
            ExecStart = "${nfqws} ${lib.escapeShellArgs nfqwsArgs}";
            Restart = "always";
            RestartSec = 3;
            CapabilityBoundingSet = [
              "CAP_NET_ADMIN"
              "CAP_NET_RAW"
            ];
            AmbientCapabilities = [
              "CAP_NET_ADMIN"
              "CAP_NET_RAW"
            ];
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            RestrictAddressFamilies = "AF_UNIX AF_INET AF_INET6 AF_NETLINK";
          };
        };
      };
    };
}
