# zik-rpi5: the gateway

Raspberry Pi 5, 8 GB, no GPU. Sits between the flat network and the upstream
router: `eth0` is `192.168.1.1/24`, `wld0` is the uplink to `192.168.0.1`.

Aspects come from `modules/hosts/zik-rpi5/default.nix` (`rpi5-common`, shared
with `zik-rpi5-sd`); the parts below are the ones whose comments repeated
what could not be inferred from the code.

## Build and deploy

Nothing is built on the Pi by default: `zik-pc` emulates aarch64 through
`boot.binfmt.emulatedSystems`, which is slow on an FX-6300. `BUILD_ON_PI=1
./scripts/rpi5-deploy.sh switch` builds there instead.

SSH is on `2222`, root by key only, `zik` has passwordless sudo.

## The aarch64 cache, and why it is not shared

`nixos-raspberrypi.cachix.org` is set only in this host's aspect, not in the
shared `nix-settings`. It answers 404 for most paths, and nix 2.34.9 fails the
entire request on a 404 instead of falling back to the next substituter. With
it in the global settings, every build on `zik-pc` broke.

## Package overrides in `modules/hosts/zik-rpi5/base.nix`

All four exist for the same reason: a check or a build input drags a Rust
toolchain into a package the gateway needs, and none of it is cached for
aarch64.

| package | what it would build | override |
| --- | --- | --- |
| `markdown-it-py` | pytest-regressions → matplotlib → rpi ffmpeg → wayland → mdbook → rustc | `doCheck = false` |
| `rpds-py` | maturin → cargo → rustc (pihole-ftl → mbedtls → jsonschema) | upstream manylinux aarch64 wheel, same version |
| `mbedtls` | jsonschema, through its checks | `doCheck = false` |
| `flock` | ronn → ruby → nokogiri → rustc, for a man page (discoteq/flock) | symlink to util-linux's compatible `flock` |

The gateway runs no python test suites, so skipping the checks costs nothing.

## Time

There is no RTC battery. `rpi5-clock` restores a saved timestamp at boot and
`timesyncd` corrects the drift once `wld0` is up. Without both, TLS
validation and ACME orders fail with clock errors after every power cut.

## Firewall

`eth0` is trusted, so the LAN is not filtered. On the uplink only `80/tcp`,
`443/tcp` and `443/udp` are open; the UDP port is Caddy's HTTP/3, without it
the browser tries QUIC, fails, and falls back on every first request.

A `3030-8800` TCP and UDP range used to be open here. It published mihomo on
7890, homer on 8086 and every other local service to the internet. It is
commented out in both `gateway.nix` and `modules/base/networking.nix` so
nobody restores it by accident.

## Port forwarding

```nix
forward "tcp" 25565                                  # wld0:25565 → zik-pc:25565
forward "tcp" 25565 { to = 7777; }                   # wld0:25565 → zik-pc:7777
forward "tcp" 8080 { host = "192.168.1.20"; }        # another machine
```

The upstream router at `192.168.0.1` has to forward the port to the Pi's
`wld0` address as well; this file only covers the second hop. Open ports
today: 25565 and 7777, TCP and UDP, to `zik-pc`.

## PAC and WPAD

Caddy serves `proxy.pac` and `wpad.dat` on `http://192.168.1.1`, sending
everything except loopback and RFC1918 addresses to mihomo on 7890. Kept for
older clients that cannot be pointed at a proxy by hand.

## Aspects kept off, and why

- `homer` — the nixpkgs package builds Dart, dart-sass, Ruby gems and rustc;
  hours of compiling and more disk than `/` has on the Pi.
- `adguardhome` — cannot run next to Pi-hole, both want the DNS port.
- `redlib`, `nitter`, `invidious`, `skylib-backend` — Rust, Nim and Crystal
  builds, enabled only after the first successful build of everything else.
- `ollama-rpi5` — measured at 4.0 GB resident out of 8, 100% CPU, ~7 tok/s.
  Too much memory for a box that also serves DNS and DHCP, too slow to drive
  an agent: one opencode turn with two tool calls took minutes.

## Verifying

```bash
ssh -p 2222 root@192.168.1.1 'readlink /run/current-system; systemctl is-system-running'
nix eval --json .#nixosConfigurations.zik-rpi5-sd.config.system.build.toplevel.drvPath
```

`nh os` returns exit code 1 after a successful activation through this
script; check the generation link and the failed units, not the exit code.
