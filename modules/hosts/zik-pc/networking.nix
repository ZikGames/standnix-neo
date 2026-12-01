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

      # Pi-hole on the gateway; the dnscrypt aspect overrides this with ::1.
      # See docs/zik-pc.md.
      networking.nameservers = [ "192.168.1.1" ];
    };
}
