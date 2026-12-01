# The portal: zkdl.su and zkdl.ru

Home page served by the gateway's Caddy, PHP under php-fpm, source in
`config/portal`. Aspect `portal`, which includes `selfhost`.

## Two domains, one application

`.su` keeps the legacy layout, `.ru` the modern one. The language follows
`Accept-Language`, not the domain: a visitor from either address gets the
same page in their language, Russian by default.

The upstream zip shipped without `index.php`; it is written in the aspect.

## Never through services.caddy.configFile

The portal adds ordinary vhosts to `services.caddy.virtualHosts`. Writing the
whole Caddyfile through `services.caddy.configFile` would replace it and take
the `selfhost` vhosts with it — the Pi-hole admin UI among them.

## Hosts and the empty 200

All four names are declared explicitly: both apexes and both `www`, because
`www.zkdl.ru` already has a public A record through the wildcard, and an
undeclared host would otherwise fall through to an empty 200 instead of a
404.

`services.pihole-ftl.settings.dns.hosts` maps all four to the LAN address, so
inside the network the portal answers from the gateway, not from the public
address.

## What is hidden

PHP includes, templates, `data/`, the Caddyfile, the README and the date
files answer 404. They are reachable from the filesystem but not over HTTP.

## Security headers, and what is deliberately absent

`Strict-Transport-Security`, `X-Content-Type-Options`, `Referrer-Policy`,
`Permissions-Policy`, and a CSP limited to `base-uri` and `object-src`. There
is no `frame-ancestors` and no `script-src`: the legacy layout embeds the
IE-only ActiveX/Active Desktop block, and either directive would break it.

## TLS

Taken from the file the `acme` aspect writes, when it exists; otherwise Caddy
falls back to its own HTTP-01. See `docs/acme.md`.

## The calendar database

PHP opens `data/calendar.db` read-write with PDO, and the copy inside the nix
store is read-only. `systemd.tmpfiles` seeds a writable copy at
`/var/lib/portal/calendar.db` on each activation (`C`, copy if changed).
Edits live only there; the store copy is the template.
