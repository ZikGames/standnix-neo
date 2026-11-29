# IP blocklists on the gateway

Module: `modules/servers/ip-blocklists.nix`, aspect `ip-blocklists`
(included in `rpi5-common`, i.e. only on `zik-rpi5`).

## Why separate from Pi-hole

Pi-hole filters **domains** via DNS. The `ShadowWhisperer/IPs` lists are
IP addresses collected from honeypots based on connection attempts. For DNS they're
useless (gravity discards them), but in netfilter they work fine.

One list is used — `Lists/Threats` (~18 thousand addresses: exploitation
attempts, compromised hosts, droppers). `Scanners` and `Probes` are not
included: in the forward direction they add nothing, and the volume is three times larger.

## How it works

Its own nftables table, separate from `nixos-fw` (which uses iptables-nft):

```
table inet ip-blocklists {
  set threats { type ipv4_addr; counter; elements = { … } }
  chain input   { type filter hook input priority -150; policy accept; … }
  chain forward { type filter hook forward priority -150; policy accept; … }
}
```

- `priority -150` — earlier than `nixos-filter-forward` (priority 0), so
  blocking happens before the allowing rules.
- `counter` on set elements — hit counters **per address**
  live in the kernel, nothing is written to the SD card.
- The list is updated once a day (`ip-blocklists-update.timer`): download,
  check that there are at least 1000 addresses, write to `/var/lib/ip-blocklists/`,
  then atomically replace the table (`nft -f`).
- If the download fails or the response is truncated — the previous list remains,
  the service exits with an error, and the reason is visible in the journal.

## Watch mode (default)

`ipBlocklists.drop = false` — the rules only count packets and pass them
through. Nothing is blocked.

To see hits:

```sh
sudo ip-blocklists
```

Output: rule counters and the top 20 addresses by packet count.

Counters are reset on each list update (once a day).

## Enable blocking

In the host config:

```nix
ipBlocklists.drop = true;

ipBlocklists.allow = [
  "203.0.113.10" # address that must never be blocked
];
```

- `allow` goes into a separate set; the blocking rule doesn't fire for
  these addresses, even if they're in the list.
- Directions: `ip saddr` (incoming) and `ip daddr` (outgoing from LAN) in the
  `forward` chain, `ip saddr` in `input`.

Before enabling, it's worth watching the counters for a week: if an address
used by a browser or game shows up in the top list, add it to `allow`.

## Verification

```sh
systemctl status ip-blocklists-apply.service
systemctl status ip-blocklists-update.timer
journalctl -u ip-blocklists-update.service -b

sudo nft list table inet ip-blocklists | head
wc -l /var/lib/ip-blocklists/threats.txt
```

If after reboot the rules are in place but the table isn't, check
`ip-blocklists-apply.service`: it brings the table up from the local file
without a network.
