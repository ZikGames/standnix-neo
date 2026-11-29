{
  den.aspects.networking.nixos =
    { ... }:
    {
      # Only what's suitable for any machine: NetworkManager, Bluetooth,
      # firewall. Hostname, DNS and addresses belong in the specific host's aspect,
      # otherwise the config can't be reused on someone else's network.
      hardware.bluetooth.enable = true;
      networking.networkmanager.enable = true;
      networking.firewall = {
        enable = true;
        backend = "iptables";
        allowedTCPPorts = [
          80
          443
          # Game servers and Spotify Connect discovery belong to the host that
          # runs them (see modules/apps/spotify.nix), not to every machine: on
          # the gateway the uplink would publish them to the internet.
          # 25565  # Minecraft
          # 27015  # Garry's Mod / Source
          # 7777   # Terraria
        ];
        allowedUDPPorts = [
          # mDNS: LAN discovery, the only port every machine plausibly needs.
          5353
          # 25565  # Minecraft
          # 27015  # Garry's Mod / Source
          # 7777   # Terraria
        ];
        # A wide 3030-8800 range used to be open here; it exposed mihomo (7890),
        # homer (8086) and every other local service to the internet.
        # allowedTCPPortRanges = [
        #   {
        #     from = 3030;
        #     to = 8800;
        #   }
        # ];
        # allowedUDPPortRanges = [
        #   {
        #     from = 3030;
        #     to = 8800;
        #   }
        # ];
      };
    };
}
