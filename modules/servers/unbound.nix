{
  den.aspects.unbound.nixos.services.unbound = {
    enable = true;
    settings.server = {
      interface = [ "127.0.0.1" ];
      port = 5335;
      access-control = [ "127.0.0.0/8 allow" ];

      do-ip6 = "no";
      prefetch = "yes";
      qname-minimisation = "yes";
      harden-glue = "yes";
      harden-dnssec-stripped = "yes";
      hide-identity = "yes";
      hide-version = "yes";
      edns-buffer-size = 1232;
    };

    # The uplink blocks outbound port 53 to everything except public resolvers,
    # so recursion (UDP or TCP to the roots) SERVFAILs here. Forward over TCP
    # to DNSSEC-capable resolvers instead; validation stays on.
    settings.forward-zone = [
      {
        name = ".";
        forward-addr = [
          "1.1.1.1"
          "9.9.9.9"
        ];
        forward-tcp-upstream = "yes";
      }
    ];
  };
}
