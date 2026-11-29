{
  ...
}:
{
  # Specific to this machine: hostname and DNS. Kept separate from the
  # `networking` aspect so that it remains suitable for someone else's network.
  den.aspects.zik-pc-networking.nixos =
    { ... }:
    {
      networking.hostName = "zik-pc";

      # DNS — Pi-hole on the gateway (`modules/servers/pihole.nix`), which also
      # forwards queries to unbound. On this host the `dnscrypt` aspect
      # overrides it with ::1 and encrypted DNS.
      networking.nameservers = [ "192.168.1.1" ];
    };
}
