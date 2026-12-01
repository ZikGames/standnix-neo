# ACME certificates through reg.ru

One certificate for `zkdl.su`, `zkdl.ru` and both wildcards, ordered by lego
from the `acme` aspect (`modules/servers/acme.nix`).

## Why DNS-01 and not HTTP-01

Caddy can order its own certificate over HTTP-01, and does so while
`secrets/rpi5/acme.yaml` is missing. DNS-01 exists for the wildcards: Let's
Encrypt refuses HTTP-01 for `*.zkdl.su` because there is no host to reach.
As a side effect nothing depends on port 80 being forwarded through the
upstream router.

## reg.ru prerequisites

The API refuses requests from an address that is not in the account's
whitelist, with `ACCESS_DENIED_FROM_IP: Access to API from this IP denied`.
Both of these have to be true before anything works:

- an alternative password (API password) exists for the account;
- the public address of the gateway, `62.183.96.183/32`, is in
  "Диапазоны IP-адресов" on the API settings page.

The credentials are sops keys `regru-username` and `regru-password`, handed
to the unit as `REGRU_USERNAME_FILE` and `REGRU_PASSWORD_FILE`. They never
appear in the store or on the command line.

## Propagation: why the wait

reg.ru accepts a TXT record immediately and publishes it to
`ns1.reg.ru`/`ns2.reg.ru` after about six minutes. Measured on 2026-12-01:

```
t=330s   _acme-challenge.zkdl.su   absent
t=360s   _acme-challenge.zkdl.su   present
```

lego checks the authoritative servers for two minutes by default and gives up
with:

```
propagation: time limit exceeded: last error: authoritative nameservers:
NS ns1.reg.ru.:53 did not return the expected TXT record
```

The record is never broken; the checker is simply early. The certificate
therefore sets:

```nix
extraLegoFlags = [ "--dns.propagation-wait=10m" ];
```

`--dns.propagation-wait` replaces the check with a fixed wait. It is a global
lego flag and must precede the subcommand, which is why it belongs in
`extraLegoFlags`: `extraLegoRunFlags` is appended after `run`, and lego
answers `flag provided but not defined: -dns.propagation-wait`.

The wait applies per challenge, and lego solves them one after another, so a
full order takes about forty minutes. Renewals pay the same cost, once every
sixty days.

## Verifying

Watch the challenge record while an order runs:

```bash
host -t TXT _acme-challenge.zkdl.ru ns1.reg.ru
systemctl is-active acme-order-renew-zkdl.su.service
```

The issuer is the proof. The placeholder that `security.acme` keeps while
there is no real certificate is self-signed:

```
issuer=CN=minica root ca ...
```

A finished order shows Let's Encrypt instead, and `cert.pem` changes date.

```bash
openssl x509 -in /var/lib/acme/zkdl.su/cert.pem -noout -issuer -enddate
```

## Failure modes

| symptom | cause |
| --- | --- |
| `ACCESS_DENIED_FROM_IP` | public address not whitelisted on the API settings page |
| `did not return the expected TXT record` after 2 min | default check window, reg.ru needs ~6 min |
| `flag provided but not defined: -dns.propagation-wait` | flag placed after the subcommand |
| order succeeds, browsers still see the old cert | Caddy not reloaded; `reloadServices` covers this |
