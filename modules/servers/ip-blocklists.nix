{ ... }:
{
  # Blocking IPs from ShadowWhisperer/IPs on the gateway. Pi-hole filters domains,
  # while these lists are addresses (honeypot feeds), so they belong in netfilter.
  #
  # Lists arrive once a day, are placed in an in-memory nftables set, and work
  # without writing to disk. By default the rule only counts hits
  # (monitoring mode); to actually block — ipBlocklists.drop = true.
  den.aspects.ip-blocklists = {
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.ipBlocklists;

        stateDir = "/var/lib/ip-blocklists";
        dataFile = "${stateDir}/threats.txt";

        url = "https://raw.githubusercontent.com/ShadowWhisperer/IPs/master/Lists/Threats";

        # Protection against an empty/truncated response: if fewer, treat as an error
        # and keep the previous list.
        minEntries = 1000;

        # In monitoring mode there is no verdict: the rule counts and passes the packet
        # on to the nixos-filter-forward chains (they are at priority 0).
        blocked = lib.optionalString cfg.drop " drop";

        # Addresses that are never blocked (own servers, CDN, games)
        allowBlock = lib.optionalString (cfg.allow != [ ]) ''
          echo "  set allow {"
          echo "    type ipv4_addr"
          echo "    elements = { ${lib.concatMapStringsSep ", " (a: a) cfg.allow} }"
          echo "  }"
        '';

        # Rule taking allow into account: `ip saddr != @allow` does not match
        # allowed addresses even if they are in the list.
        matchRule =
          field:
          "    counter ${field} @threats" + lib.optionalString cfg.drop " ${field} != @allow${blocked}";

        nft = lib.getExe' pkgs.nftables "nft";

        applyScript = ''
          set -eu
          rules=$(mktemp)
          trap 'rm -f "$rules"' EXIT

          {
            echo "destroy table inet ip-blocklists"
            echo "table inet ip-blocklists {"
            echo "  set threats {"
            echo "    type ipv4_addr"
            echo "    counter"
            if [ -s ${lib.escapeShellArg dataFile} ]; then
              echo "    elements = {"
              sed -e 's/^/      /' -e '$!s/$/,/' ${lib.escapeShellArg dataFile}
              echo "    }"
            fi
            echo "  }"
            ${allowBlock}
            echo "  chain input {"
            echo "    type filter hook input priority -150; policy accept;"
            echo ${lib.escapeShellArg (matchRule "ip saddr")}
            echo "  }"
            echo "  chain forward {"
            echo "    type filter hook forward priority -150; policy accept;"
            echo ${lib.escapeShellArg (matchRule "ip saddr")}
            echo ${lib.escapeShellArg (matchRule "ip daddr")}
            echo "  }"
            echo "}"
          } > "$rules"

          # First a syntax check, then atomic replacement of the table
          ${nft} -c -f "$rules"
          ${nft} -f "$rules"
        '';

        apply = pkgs.writeShellScript "ip-blocklists-apply" applyScript;

        updateScript = ''
          set -eu
          mkdir -p ${lib.escapeShellArg stateDir}
          tmp=$(mktemp)
          trap 'rm -f "$tmp"' EXIT

          curl -fsSL --retry 3 --retry-delay 5 ${lib.escapeShellArg url} \
            | grep -E '^([0-9]{1,3}\.){3}[0-9]{1,3}$' \
            | sort -u > "$tmp"

          count=$(wc -l < "$tmp")
          if [ "$count" -lt ${toString minEntries} ]; then
            echo "too few entries: $count, keeping the previous list" >&2
            exit 1
          fi

          mv "$tmp" ${lib.escapeShellArg dataFile}
          echo "list updated: $count addresses"
          exec ${apply}
        '';

        hardening = {
          ProtectSystem = "strict";
          ProtectHome = true;
          PrivateTmp = true;
          PrivateDevices = true;
          DevicePolicy = "closed";
          ProtectControlGroups = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          RestrictAddressFamilies = "AF_UNIX AF_INET AF_INET6 AF_NETLINK";
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          LockPersonality = true;
        };
      in
      {
        options.ipBlocklists = {
          drop = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = ''
              Drop packets from/to addresses in the lists.
              Default is false — counters only, no blocking.
            '';
          };

          allow = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "203.0.113.10" ];
            description = ''
              IPv4 addresses that are not blocked even if they are in the list.
            '';
          };
        };

        config = {
          systemd.services.ip-blocklists-apply = {
            description = "nftables: apply IP blocklists";
            wantedBy = [ "multi-user.target" ];
            after = [ "local-fs.target" ];
            path = [
              pkgs.nftables
              pkgs.coreutils
              pkgs.gnused
            ];
            serviceConfig = lib.mkMerge [
              hardening
              {
                Type = "oneshot";
                RemainAfterExit = true;
                MemoryDenyWriteExecute = true;
                CapabilityBoundingSet = [ "CAP_NET_ADMIN" ];
              }
            ];
            script = applyScript;
          };

          systemd.services.ip-blocklists-update = {
            description = "nftables: update IP blocklists";
            after = [
              "network-online.target"
              "ip-blocklists-apply.service"
            ];
            wants = [ "network-online.target" ];
            path = [
              pkgs.curl
              pkgs.gnugrep
              pkgs.nftables
              pkgs.coreutils
              pkgs.gnused
            ];
            serviceConfig = lib.mkMerge [
              hardening
              {
                Type = "oneshot";
                # StateDirectory creates /var/lib/ip-blocklists before the mount
                # namespace is set up. A bare ReadWritePaths on a missing path
                # fails with 226/NAMESPACE, which is why every update since the
                # first boot died before the script could mkdir.
                StateDirectory = "ip-blocklists";
              }
            ];
            script = updateScript;
          };

          systemd.timers.ip-blocklists-update = {
            description = "Daily update of IP blocklists";
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = "daily";
              Persistent = true;
              RandomizedDelaySec = "1h";
              Unit = "ip-blocklists-update.service";
            };
          };

          # Viewing hits: counters live in the kernel and are not written to disk.
          environment.systemPackages = [
            (pkgs.writeShellScriptBin "ip-blocklists" ''
              set -eu
              echo "== rules =="
              ${nft} list chain inet ip-blocklists input 2>/dev/null || echo "table has not been applied yet"
              ${nft} list chain inet ip-blocklists forward 2>/dev/null || true
              echo
              echo "== hits by address (packets/address) =="
              hits=$(${nft} list set inet ip-blocklists threats 2>/dev/null \
                | tr ',' '\n' \
                | sed -n 's/.*\([0-9]\{1,3\}\(\.[0-9]\{1,3\}\)\{3\}\) counter packets \([0-9]*\) bytes.*/\3 \1/p' \
                | grep -v '^0 ' \
                | sort -rn \
                | head -20)
              if [ -n "$hits" ]; then
                echo "$hits"
              else
                echo "(no hits)"
              fi
            '')
          ];
        };
      };
  };
}
