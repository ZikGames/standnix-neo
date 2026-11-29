{ den, ... }:
let
  secretsFile = ../../secrets/rpi5/pihole.yaml;
  blocklistFile = ../../secrets/rpi5/pihole-blocklist.yaml;
  hasSecrets = builtins.pathExists secretsFile;
  hasBlocklist = builtins.pathExists blocklistFile;

  # Domain lists by the same author as ShadowWhisperer/IPs.
  # /IPs contains IP addresses, but gravity only understands domains: IP entries
  # it discards with the warning "Sample of non-domain entries".
  remoteLists = [
    {
      name = "ShadowWhisperer Ads";
      url = "https://raw.githubusercontent.com/ShadowWhisperer/BlockLists/master/Lists/Ads";
    }
    {
      name = "ShadowWhisperer Malware";
      url = "https://raw.githubusercontent.com/ShadowWhisperer/BlockLists/master/Lists/Malware";
    }
    {
      name = "ShadowWhisperer Tracking";
      url = "https://raw.githubusercontent.com/ShadowWhisperer/BlockLists/master/Lists/Tracking";
    }
  ];
in
{
  den.aspects.pihole = {
    includes = [
      den.aspects.selfhost
      den.aspects.unbound
      den.aspects.sops
    ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.selfhost;
        pcfg = config.services.pihole-ftl;
        webPort = 8081;
        lanSubnet = "${lib.concatStringsSep "." (lib.take 3 (lib.splitString "." cfg.lanAddress))}.0/24";

        blocklistTemplate = "pihole-blocklist.txt";

        lists =
          map (l: {
            url = l.url;
            type = "block";
            enabled = true;
            description = l.name;
          }) remoteLists
          ++ lib.optional hasBlocklist {
            url = "file://${config.sops.templates.${blocklistTemplate}.path}";
            type = "block";
            enabled = true;
            description = "custom list (sops)";
          };

        payloads = map (
          l:
          builtins.toJSON {
            inherit (l) type enabled;
            address = l.url;
            comment = l.description;
          }
        ) lists;

        # The stock pihole-ftl-setup from nixpkgs re-adds
        # lists on every boot and fails on the response "The item is already present"
        # (fixed in nixpkgs 6dadaf4, but nixos-raspberrypi pulls ac588ef).
        # Here the same logic, but only missing lists are added.
        setupScript = ''
          # api.sh accesses API_URL before assignment — cannot use -u
          set +u
          set -eo pipefail
          pihole=${lib.getExe pcfg.piholePackage}
          jq=${lib.getExe pkgs.jq}

          # The MAC vendor list is needed by FTL to display clients
          ${lib.getExe pkgs.curl} --retry 3 --retry-delay 5 ${lib.escapeShellArg pcfg.macvendorURL} -o ${lib.escapeShellArg pcfg.settings.files.macvendor} || echo "Failed to download MAC database"

          # No empty database — create it via gravity and ask FTL to reload
          if [ ! -f ${lib.escapeShellArg pcfg.settings.files.gravity} ]; then
            $pihole -g
            ${lib.getExe' pkgs.procps "kill"} -s SIGRTMIN "$(systemctl show --property MainPID --value ${config.systemd.services.pihole-ftl.name})"
          fi

          # shellcheck disable=SC1091
          source ${pcfg.piholePackage}/share/pihole/advanced/Scripts/api.sh
          # shellcheck disable=SC1091
          source ${pcfg.piholePackage}/share/pihole/advanced/Scripts/utils.sh

          any_failed=0

          addList() {
            local payload="$1" result type
            echo "Adding list: $payload"
            type=$($jq -r '.type' <<< "$payload")
            result=$(PostFTLData "lists?type=$type" "$payload" || true)

            if $jq -e '.error == null' <<< "$result" >/dev/null 2>&1; then
              echo "Added: $($jq -r '.lists[0].address // "?"' <<< "$result")"
            elif $jq -e '
              .error.key == "database_error"
              and .error.hint == "The item is already present"
            ' <<< "$result" >/dev/null 2>&1; then
              echo "List already present"
            else
              echo "Error: $($jq -c '.error' <<< "$result")"
              any_failed=1
            fi
          }

          for _ in 1 2 3; do
            (TestAPIAvailability) && break
            echo "Retrying API shortly..."
            ${lib.getExe' pkgs.coreutils "sleep"} .5s
          done

          LoginAPI

          ${lib.concatMapStringsSep "\n" (p: "addList ${lib.escapeShellArg p}") payloads}

          $pihole -g
          exit $any_failed
        '';

        # gravity does not start on its own: without a timer, lists would only be updated
        # at boot, and edits to the sops list would not be picked up at all.
        gravityHardening = {
          NoNewPrivileges = true;
          PrivateTmp = true;
          PrivateDevices = true;
          DevicePolicy = "closed";
          ProtectSystem = "strict";
          ProtectHome = "read-only";
          ProtectControlGroups = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ReadWritePaths = [
            pcfg.configDirectory
            pcfg.stateDirectory
            pcfg.logDirectory
          ];
          RestrictAddressFamilies = "AF_UNIX AF_INET AF_INET6 AF_NETLINK";
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          MemoryDenyWriteExecute = true;
          LockPersonality = true;
        };
      in
      {
        # The admin UI is LAN-only. Do not use `bind` here: it makes Caddy open
        # a separate server on 192.168.1.1:443 holding only this vhost, and
        # every other host that arrives at that address (the portal on LAN,
        # since Pi-hole resolves zkdl.ru to the gateway) gets an empty 200
        # instead of its site. Keep the vhost in the shared :443 server and
        # refuse clients that are not on the home network.
        selfhost.vhosts.pihole = {
          port = webPort;
          extraConfig = ''
            @notlan not remote_ip ${lanSubnet}
            respond @notlan 403
          '';
        };

        services.pihole-ftl = {
          enable = true;
          privacyLevel = 1;
          queryLogDeleter.enable = true;

          inherit lists;

          settings = {
            dns = {
              interface = cfg.lanInterface;
              upstreams = [ "127.0.0.1#5335" ];
              hosts = map (n: "${cfg.lanAddress} ${n}.${cfg.domain}") (lib.attrNames cfg.vhosts);
            };

            dhcp.active = false;

            webserver.domain = lib.mkDefault "pihole.${cfg.domain}";
          };
        };

        systemd.services.pihole-ftl-setup.script = lib.mkForce setupScript;

        systemd.services.pihole-gravity = {
          description = "Pi-hole gravity (list updates)";
          after = [ "pihole-ftl.service" ];
          wants = [ "pihole-ftl.service" ];
          serviceConfig = gravityHardening // {
            Type = "oneshot";
            User = pcfg.user;
            Group = pcfg.group;
            ExecStart = "${lib.getExe pcfg.piholePackage} -g";
          };
        };

        systemd.timers.pihole-gravity = {
          description = "Daily update of Pi-hole lists";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = "daily";
            Persistent = true;
            Unit = "pihole-gravity.service";
          };
        };

        # No unit of its own: this option is the compatibility shim that fills
        # pihole-FTL's webserver settings (port, domain, webroot). The vhost
        # above proxies to exactly this port.
        services.pihole-web = {
          enable = true;
          ports = [ "127.0.0.1:${toString webPort}" ];
        };

        networking.firewall.interfaces.${cfg.lanInterface} = {
          allowedTCPPorts = [ 53 ];
          allowedUDPPorts = [ 53 ];
        };

        sops.secrets = lib.mkMerge [
          (lib.mkIf hasSecrets {
            pihole-env = {
              sopsFile = secretsFile;
              restartUnits = [ "pihole-ftl.service" ];
            };
          })
          (lib.mkIf hasBlocklist {
            pihole-blocklist = {
              sopsFile = blocklistFile;
            };
          })
        ];

        sops.templates.${blocklistTemplate} = lib.mkIf hasBlocklist {
          content = config.sops.placeholder.pihole-blocklist;
          # gravity reads the list as the pihole user
          mode = "0440";
          group = pcfg.group;
          restartUnits = [ "pihole-gravity.service" ];
        };

        systemd.services.pihole-ftl.serviceConfig.EnvironmentFile =
          lib.mkIf hasSecrets config.sops.secrets.pihole-env.path;
      };
  };
}
