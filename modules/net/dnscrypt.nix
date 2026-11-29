{
  lib,
  ...
}:
{
  # Encrypted DNS for the desktop. The gateway's Pi-hole and unbound are
  # bypassed on purpose: their upstream queries are plain DNS to the ISP,
  # where blocked domains can be poisoned. Queries to ::1:53 are redirected
  # to dnscrypt-proxy on port 51.
  den.aspects.dnscrypt.nixos =
    { ... }:
    {
      # The host aspect points DNS at the Pi-hole; force ::1 instead,
      # otherwise dnscrypt is never asked.
      networking.nameservers = lib.mkForce [ "::1" ];
      networking.networkmanager.dns = "none";

      services.dnscrypt-proxy = {
        enable = true;
        settings.listen_addresses = [ "[::1]:51" ];
      };

      networking.firewall.extraCommands = ''
        ip6tables --table nat --flush OUTPUT
        ${lib.flip (lib.concatMapStringsSep "\n") [ "udp" "tcp" ] (proto: ''
          ip6tables --table nat --append OUTPUT \
            --protocol ${proto} --destination ::1 --destination-port 53 \
            --jump REDIRECT --to-ports 51
        '')}
      '';
    };
}
