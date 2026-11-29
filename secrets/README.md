# Secrets (sops-nix)

Encrypted files live here and are committed to git. Until a file exists, the configuration builds
as before: the user password uses `initialPassword`, and the mihomo secret is placed manually.

**Quick path:** `./secrets/init.sh` creates the keys, fills in `.sops.yaml` and creates the mihomo secret (details below).

| file | who decrypts | what's inside |
|---|---|---|
| `zik-pc.yaml` | zik-pc | `zik-password`: hash of user zik's password |
| `rpi5/mihomo.yaml` | zik-rpi5 | `mihomo-proxies`: proxies for mihomo |
| `rpi5/pihole.yaml` | zik-rpi5 | `pihole-env`: Pi-hole web interface password |
| `rpi5/nitter.yaml` | zik-rpi5 | `nitter-sessions`: X account sessions |
| `rpi5/invidious.yaml` | zik-rpi5 | `invidious-secrets`, `invidious-companion-env` |
| `rpi5/wifi.yaml` | zik-rpi5 | `wifi-psk`: home Wi-Fi password |

Each service has its own file, so secrets can be set up one at a time: a service without a file builds as before.

## Setup (one time)

1. Key for editing secrets (private, stays only with you):
   ```console
   nix-shell -p age --run 'mkdir -p ~/.config/sops/age && age-keygen -o ~/.config/sops/age/keys.txt'
   ```
   The command will print a public key `age1…`, which is `&admin` in `.sops.yaml`.
   Don't delete or lose the file `~/.config/sops/age/keys.txt`: without it the secrets can't be opened.
   This is one key for all secrets. Keep the GitHub key (`~/.ssh/id_ed25519`) separate: it's easier to reissue, and it shouldn't
   open secrets if you lose or compromise it.
2. PC key (from the host SSH key):
   ```console
   nix-shell -p ssh-to-age --run 'cat /etc/ssh/ssh_host_ed25519_key.pub | ssh-to-age'
   ```
   The result is `&zik-pc`. For rpi5: `ssh-keyscan <rpi5 address> | ssh-to-age`, which is `&zik-rpi5`.
3. Insert the three keys into `.sops.yaml` in place of `REPLACE_ME`.

## User password

By default your current password stays: its hash is put into the secret, you don't need to know the plaintext. The same one works for login and for `sudo`
(there's no separate sudo password).

```console
sudo getent shadow zik | cut -d: -f2                    # hash of the current password (starts with $y$ or $6$)
nix-shell -p sops --run 'sops secrets/zik-pc.yaml'      # in the editor: zik-password: '<this hash>'  (in single quotes, it contains $)
git add secrets/zik-pc.yaml                             # flake only sees files in git
```

For a new password instead of the old one: `nix-shell -p mkpasswd --run 'mkpasswd -m yescrypt'`, and use this hash instead of the copied one.
If your password matches `121312`, which was in `initialPassword` in the public repository history, consider it compromised
(it's not open via SSH: port 22 is closed in the PC firewall), and change it whenever you like: just substitute another hash.

**Check first, then apply:**
```console
nix run .#zik-pc -- test      # applies without writing to the bootloader; a reboot will restore the previous one
```
Then in a new terminal `sudo -k; sudo true` (it should accept the password whose hash is in the file). If all is well, `-- switch`.

After enabling the secret `users.mutableUsers = false`: the `passwd` command no longer persists,
the password only changes in `secrets/zik-pc.yaml`. Root and other users without passwords are locked.

## mihomo

```console
./secrets/init.sh
```

The script reads the current `/var/lib/private/mihomo/secret.yaml` from rpi5 (will ask for the sudo password once), puts it as `mihomo-proxies`
into `secrets/rpi5/mihomo.yaml`, encrypts it (both you and rpi5 can read it) and does `git add`. The temporary copy on rpi5 and on your machine is deleted.
Next, apply the config on rpi5 with the command from the script's output. Manually the same thing: `sops secrets/rpi5/mihomo.yaml` and in the editor
`mihomo-proxies: |` with a two-space indent for the content. The `mihomo` aspect passes the decrypted file to the service via systemd credentials.

## Notes

- The decryption key on the PC is the host SSH key `/etc/ssh/ssh_host_ed25519_key`: it's on the root partition
  and isn't erased by hidden-file cleanup in `~`. But `~/.config/sops/age/keys.txt` needs to be
  added to the keep list during such cleanup.
- If you reinstall the system, save `/etc/ssh/ssh_host_ed25519_key`, otherwise you'll have to re-encrypt
  the secrets (`sops updatekeys`) with the new key.
- Similarly you can hook up `authKeyFile` for tailscale (commented out in `net/tailscale.nix`).

## rpi5 Wi-Fi

The `rpi5-wifi` aspect enables `wpa_supplicant` on `wld0` and reads the password from `secrets/rpi5/wifi.yaml`.
The SSID is set in `modules/hosts/zik-rpi5/wifi.nix` (`RT-5GPON-DF70`); if the network is different, change the `ssid` string.

```console
nix-shell -p sops --run 'sops secrets/rpi5/wifi.yaml'
# in the editor:
wifi-psk: "wifi-password"
git add secrets/rpi5/wifi.yaml
```

Until the file exists, the module builds but Wi-Fi isn't enabled. After adding the secret:
`NIX_SSHOPTS='-p 2222' nixos-rebuild switch --flake .#zik-rpi5 --target-host zik@192.168.1.1 --sudo`.

## Other rpi5 secrets

Each file is created with `nix-shell -p sops --run 'sops secrets/rpi5/<name>.yaml'` and added to git.

```yaml
# rpi5/pihole.yaml: Pi-hole web interface password
pihole-env: |
  FTLCONF_webserver_api_password=choose-a-password
# rpi5/nitter.yaml: sessions.jsonl, one JSON line per X account
nitter-sessions: |
  {"kind": "cookie", ...}
# rpi5/invidious.yaml: HMAC key and companion key (exactly 16 characters), same key for the container
invidious-secrets: |
  {"hmac_key": "…", "invidious_companion_key": "1234567890abcdef"}
invidious-companion-env: |
  SERVER_SECRET_KEY=1234567890abcdef
```

Keys can be generated like this: `pwgen 16 1` (companion) and `pwgen 20 1` (hmac). Without `rpi5/pihole.yaml` the Pi-hole web interface will have no password
(it only listens on 127.0.0.1 and is exposed via Caddy), so it's better to set it up right away.
