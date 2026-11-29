{
  self,
  ...
}:
{
  flake.nixosModules.focus =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.focus;

      # Only loopback and the home LAN survive; everything else is dropped
      # except the hosts listed in `focus.allowedHosts` on TCP 443.
      # The gateway is on this subnet, so DHCP, DNS and local services keep working.
      lan = "192.168.1.0/24";
      hosts = lib.escapeShellArgs cfg.allowedHosts;

      focus = pkgs.writeShellApplication {
        name = "focus";
        runtimeInputs = with pkgs; [
          coreutils
          gawk
          glibc.bin
          nftables
          procps
          systemd
        ];
        text = ''
          usage() {
            echo "usage: focus on|off|status" >&2
          }

          apply() {
            if nft list table inet focus >/dev/null 2>&1; then
              echo "focus: already on"
              return 0
            fi

            nft add table inet focus
            nft 'add chain inet focus output { type filter hook output priority -10; policy drop; }'
            nft add rule inet focus output oifname "lo" accept
            nft add rule inet focus output ip daddr 127.0.0.0/8 accept
            nft add rule inet focus output ip6 daddr ::1 accept
            nft add rule inet focus output ip daddr ${lan} accept
            nft add rule inet focus output ip6 daddr fe80::/10 accept
            nft add rule inet focus output ip daddr 255.255.255.255 udp dport 67 accept

            # Opencode and its API: allow only these hostnames, resolved now.
            # The IPs are pinned until the mode is toggled again; behind a CDN
            # they may be shared with unrelated sites.
            hosts=(${hosts})
            nft add set inet focus api4 '{ type ipv4_addr; }'
            nft add rule inet focus output ip daddr @api4 tcp dport 443 accept
            for host in "''${hosts[@]}"; do
              ips=$(getent ahostsv4 "$host" | awk '{ print $1 }' | sort -u || true)
              if [ -n "$ips" ]; then
                while IFS= read -r ip; do
                  nft add element inet focus api4 "{ $ip }"
                done <<< "$ips"
              fi
            done

            # The network is dead for them anyway; this just closes what is open.
            for app in telegram-desktop equibop vesktop thunderbird; do
              pkill -TERM -x "$app" 2>/dev/null || true
            done

            echo "focus: on"
          }

          revert() {
            if nft list table inet focus >/dev/null 2>&1; then
              nft delete table inet focus
            fi
            echo "focus: off"
          }

          cmd="''${1:-status}"

          case "$cmd" in
            on | off | apply | revert | status) ;;
            *)
              usage
              exit 2
              ;;
          esac

          if [ "$(id -u)" -ne 0 ]; then
            echo "focus: must run as root (sudo focus $cmd)" >&2
            exit 1
          fi

          case "$cmd" in
            on) exec systemctl start focus-mode.service ;;
            off) exec systemctl stop focus-mode.service ;;
            apply) apply ;;
            revert) revert ;;
            status)
              if nft list table inet focus >/dev/null 2>&1; then
                echo "focus: on"
                nft list set inet focus api4 2>/dev/null || true
              else
                echo "focus: off"
              fi
              systemctl is-active focus-mode.service || true
              ;;
          esac
        '';
      };
    in
    {
      options.focus.enable = lib.mkEnableOption "focus mode: local AI only, no internet";

      options.focus.allowedHosts = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [
          "opencode.ai"
          "models.opencode.ai"
        ];
        description = ''
          Hostnames reachable on TCP port 443 while focus mode is on.
          They are resolved each time the mode is switched on.
        '';
      };

      config = {
        environment.systemPackages = [ focus ];

        systemd.services.focus-mode = {
          description = "Focus mode: local AI only, no internet";
          wantedBy = lib.optionals cfg.enable [ "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${focus}/bin/focus apply";
            ExecStop = "${focus}/bin/focus revert";
          };
        };
      };
    };

  den.aspects.focus = {
    nixos.imports = [ self.nixosModules.focus ];

    nixos.specialisation.focus = {
      inheritParentConfig = true;
      configuration = {
        focus.enable = true;
        # Otherwise this entry carries the same label as the normal system
        # and the GRUB menu shows two identical names.
        system.nixos.label = "focus";
      };
    };
  };
}
