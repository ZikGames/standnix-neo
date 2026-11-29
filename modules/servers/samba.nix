{
  # "Homegroup" for older clients (Windows Vista, etc.):
  # workgroup + shared folder over SMB2 + NetBIOS network browsing.
  # Listens on LAN (eth0) and the upstream router network (wld0, 192.168.0.x). SMB1 is disabled: Vista supports SMB 2.0.
  den.aspects.samba.nixos =
    { ... }:
    {
      users.users.smbshare = {
        isSystemUser = true;
        group = "smbshare";
      };
      users.groups.smbshare = { };

      systemd.tmpfiles.rules = [ "d /srv/share 0775 smbshare smbshare - -" ];

      # Access from the router network (192.168.0.x) via wld0 — only from addresses in this subnet,
      # so SMB is not exposed to the internet if the router has port forwarding or DMZ.
      networking.firewall.extraCommands = ''
        iptables -A nixos-fw -i wld0 -s 192.168.0.0/24 -p tcp -m multiport --dports 139,445 -j nixos-fw-accept
        iptables -A nixos-fw -i wld0 -s 192.168.0.0/24 -p udp -m multiport --dports 137,138 -j nixos-fw-accept
      '';

      services.samba = {
        enable = true;
        openFirewall = false; # eth0 is in trustedInterfaces, for wld0 only the 192.168.0.0/24 subnet, see extraCommands
        nmbd.enable = true; # NetBIOS: shown in "Network" on Vista
        settings = {
          global = {
            workgroup = "WORKGROUP";
            "server string" = "zik-rpi5";
            "netbios name" = "ZIK-RPI5";
            "server min protocol" = "SMB2_02";
            "server role" = "standalone server";
            "map to guest" = "Bad User";
            "interfaces" = "lo eth0 wld0";
            "bind interfaces only" = "yes";
            "hosts allow" = "192.168.1.0/24 192.168.0.0/24 127.0.0.1";
            "hosts deny" = "0.0.0.0/0";
          };
          share = {
            path = "/srv/share";
            browseable = "yes";
            "read only" = "no";
            "guest ok" = "yes";
            "force user" = "smbshare";
            "force group" = "smbshare";
            "create mask" = "0664";
            "directory mask" = "0775";
          };
        };
      };

      # Discovery for Windows 10/11 (Vista uses NetBIOS from nmbd).
      services.samba-wsdd = {
        enable = true;
        interface = "eth0";
      };
    };
}
