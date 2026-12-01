{
  den.aspects.rpi5-gateway.nixos =
    { pkgs, ... }:
    let
      # PAC for older clients (Windows Vista, etc.): everything except local addresses goes to mihomo.
      pacFile = pkgs.writeText "proxy.pac" ''
        function FindProxyForURL(url, host) {
          if (isPlainHostName(host) ||
              shExpMatch(host, "*.lan") ||
              shExpMatch(host, "*.local") ||
              host == "localhost") {
            return "DIRECT";
          }
          if (/^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/.test(host) &&
              (isInNet(host, "10.0.0.0", "255.0.0.0") ||
               isInNet(host, "172.16.0.0", "255.240.0.0") ||
               isInNet(host, "192.168.0.0", "255.255.0.0") ||
               isInNet(host, "127.0.0.0", "255.0.0.0"))) {
            return "DIRECT";
          }
          return "PROXY 192.168.1.1:7890";
        }
      '';
      pacDir = pkgs.linkFarm "pac" [
        {
          name = "proxy.pac";
          path = pacFile;
        }
        {
          name = "wpad.dat";
          path = pacFile;
        }
      ];
      # LAN address of the machine to which ports are forwarded (check Kea leases).
      zikPc = "192.168.1.10";

      # forward "tcp" 25565              -> wld0:25565 => zik-pc:25565
      # forward "tcp" 25565 { to = 7777; } -> wld0:25565 => zik-pc:7777
      forward =
        proto: port:
        {
          to ? port,
          host ? zikPc,
        }:
        {
          inherit proto;
          sourcePort = port;
          destination = "${host}:${toString to}";
        };
    in
    {
      services.fail2ban.enable = true;

      services.caddy = {
        enable = true;
        virtualHosts."http://192.168.1.1".extraConfig = ''
          root * ${pacDir}
          @pac path /proxy.pac /wpad.dat
          header @pac Content-Type application/x-ns-proxy-autoconfig
          file_server
        '';
      };

      networking.firewall = {
        enable = true;
        trustedInterfaces = [ "eth0" ];
        backend = "iptables";
        allowedTCPPorts = [
          80
          443
        ];
        allowedUDPPorts = [
          # Caddy advertises HTTP/3; without this the browser tries QUIC and
          # falls back on every first request.
          443
        ];
        # A 3030-8800 range used to be open here; it published mihomo on 7890
        # and every other local service. Do not restore it, see docs/zik-rpi5.md.
      };

      networking.nat = {
        enable = true;
        externalInterface = "wld0";
        internalInterfaces = [ "eth0" ];

        # Port forwarding from wld0 to machines on the LAN. The upstream router
        # (192.168.0.1) must forward the port to the Pi's wld0 address as well.
        forwardPorts = [
          (forward "tcp" 25565 { })
          (forward "udp" 25565 { })
          (forward "tcp" 7777 { })
          (forward "udp" 7777 { })
          # (forward "tcp" 2223 { to = 22; })
          # (forward "tcp" 8080 { host = "192.168.1.20"; })
        ];
      };
    };
}
