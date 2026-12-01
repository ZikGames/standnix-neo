# Pi-hole: blocklists

Config: `modules/servers/pihole.nix`, aspect `pihole` (only `zik-rpi5`).
Web interface: `https://pihole.<domain>` (internally — `127.0.0.1:8081`).

## Which lists are enabled

| List | What it blocks |
| --- | --- |
| `ShadowWhisperer/BlockLists` → `Lists/Ads` | ads, banners, widgets |
| `ShadowWhisperer/BlockLists` → `Lists/Malware` | phishing, PUP, browser hijackers |
| `ShadowWhisperer/BlockLists` → `Lists/Tracking` | analytics, telemetry, trackers |
| own list from sops | whatever you add manually |

### Why not `ShadowWhisperer/IPs`

`IPs` is a list of IP addresses (`1.10.247.84`, `1.12.70.212`, …) collected from
honeypots. Pi-hole filters DNS, i.e. **domains**. Gravity discards IP entries
with the warning `Sample of non-domain entries`, so such a list is useless in
Pi-hole.

The domain equivalent from the same author is `ShadowWhisperer/BlockLists`: the same
categories (Ads, Malware, Tracking, Scam, Adult…), but as domains.

If IP addresses are really needed — their place is in nftables (blocking incoming
traffic on the gateway), not in DNS.

## Own list in sops

The file `secrets/rpi5/pihole-blocklist.yaml` (it's encrypted in git). If the file
is missing — the list simply isn't included, everything else works.

To create:

```sh
cd ~/standnix
sops secrets/rpi5/pihole-blocklist.yaml
```

In the editor that opens, enter domains (one per line):

```yaml
blocklist: |
  ads.example.com
  tracker.example.net
```

Save and exit — sops will encrypt the file with the rule from `.sops.yaml`
(`secrets/rpi5/*.yaml`, keys admin and zik-rpi5).

Then:

```sh
git add secrets/rpi5/pihole-blocklist.yaml
```

Flake doesn't see untracked files, so without `git add` the list won't appear
in the config.

### How it works

1. `sops.secrets.pihole-blocklist` decrypts the file.
2. `sops.templates."pihole-blocklist.txt"` renders it to
   `/run/secrets/rendered/pihole-blocklist.txt` with permissions `0440 root:pihole`
   (gravity reads the list as the `pihole` user).
3. An entry is added to `services.pihole-ftl.lists`:
   `file:///run/secrets/rendered/pihole-blocklist.txt`.

Pi-hole v6 can read local lists via `file://`; before reading, gravity checks
that the file exists and is accessible to the `pihole` user.

## Updating lists

- `pihole-ftl-setup` adds missing lists at boot and runs
  `pihole -g` (gravity). The script is idempotent: a repeated run doesn't fail on
  "The item is already present".
- `pihole-gravity.timer` runs `pihole-gravity.service` once a day
  (`pihole -g`) so that removed lists are updated and edits to the sops list
  are applied without a reboot.

To apply an edit to the sops list immediately, without waiting for the timer:

```sh
sudo systemctl start pihole-gravity.service
```

(the same command is run automatically when the secret changes —
`sops.templates` contains `restartUnits`).

## Verification

```sh
./scripts/rpi5-deploy.sh status          # failed services, ports
systemctl status pihole-gravity.timer
journalctl -u pihole-ftl-setup.service -b
```

In the web interface: **Settings → Lists** — you can see all lists and the number
of domains in each.

## The reverse proxy in front of the admin UI

`selfhost.vhosts.pihole` proxies to `127.0.0.1:8081` and answers 403 to
anything outside `lanSubnet`. Two traps live here.

**Do not use `bind` in this vhost.** Caddy would open a second server on
`192.168.1.1:443` holding only this site, and every other host arriving at
that address would get an empty 200 instead of its page — the portal on the
LAN, because Pi-hole resolves `zkdl.ru` to the gateway. The vhost belongs in
the shared `:443` server.

**`services.pihole-web` is a shim, not a service.** It has no unit of its
own; the option fills pihole-FTL's webserver settings (port, domain,
webroot), and the vhost above proxies to exactly that port.

## Old lists

StevenBlack and hagezi pro were removed from the config, but remain in the Pi-hole
database (Nix can only add lists, not remove them). They continue to work.

Remove them when convenient: **Settings → Lists** in the web interface, then
run `pihole -g` (the update button or `pihole-gravity.service`).
