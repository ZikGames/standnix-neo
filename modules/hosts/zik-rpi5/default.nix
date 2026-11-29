{ den, ... }:
{
  # Common set of gateway aspects. `zik-rpi5-sd` includes it directly: this way the host
  # definitely gets rpi5-hardware (and with it the raspberry-pi-5.base module, which
  # declares boot.loader.raspberry-pi).
  den.aspects.rpi5-common.includes = with den.aspects; [
    base
    rpi5-hardware
    rpi5
    rpi5-clock
    rpi5-gateway
    rpi5-wifi
    # tuifimanager

    # syncthing-server
    mihomo
    samba

    # Gateway DHCP and DNS: Kea assigns addresses, Pi-hole answers DNS, unbound resolves
    kea
    unbound
    pihole

    # IP filtering with nftables (ShadowWhisperer/IPs lists).
    # By default it only counts hits; to block —
    # ipBlocklists.drop = true in the host config.
    ip-blocklists

    # Local LLM for opencode on the LAN (gemma3:4b, CPU only).
    ollama-rpi5

    # Home page: zkdl.ru modern, zkdl.su legacy, en by Accept-Language.
    portal

    # DPI bypass (YouTube, Discord): nfqws rewrites TLS ClientHello.
    # Does not help with IP-based blocks — useless for Telegram.
    zapret

    # one at a time, after the first successful build: Rust, Nim, and Crystal take a long time to build
    # redlib
    # nitter
    # invidious
    # skylib-backend # first put the hashes in pkgs/skylib-backend/_package.nix

    # homer: its nixpkgs package builds Dart, dart-sass, Ruby gems and rustc
    # (cargo-auditable) — none of that is cached for aarch64, so on the Pi it is
    # hours of compiling and more disk than / has. Serve an upstream release
    # instead, or turn it back on where the closure is substitutable.
    # homer
    # ACME with DNS-01 through reg.ru, credentials in secrets/rpi5/acme.yaml.
    # Without that file the aspect only enables security.acme and Caddy keeps
    # issuing its own HTTP-01 certificates.
    acme
    selfhost
    # adguardhome # not together with pihole: both listen on DNS
  ];

  den.aspects.zik-rpi5-sd.includes = [ den.aspects.rpi5-common ];
}
