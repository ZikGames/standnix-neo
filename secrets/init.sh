#!/usr/bin/env nix-shell
#! nix-shell -i bash -p age ssh-to-age sops openssh git
# One-command initial setup of secrets: age keys, .sops.yaml and the mihomo secret.
# Run from the repository: ./secrets/init.sh   (will ask for the rpi5 sudo password to read the current secret.yaml)
# The rpi5 address can be overridden: RPI5_HOST=192.168.1.1 RPI5_PORT=2222 RPI5_USER=zik ./secrets/init.sh
set -euo pipefail

RPI5_HOST="${RPI5_HOST:-192.168.1.1}"
RPI5_PORT="${RPI5_PORT:-2222}"
RPI5_USER="${RPI5_USER:-zik}"

cd "$(dirname "$(readlink -f "$0")")/.."

# 1. key for editing secrets (one for all secrets, separate from the GitHub key)
keyfile="$HOME/.config/sops/age/keys.txt"
if [ ! -f "$keyfile" ]; then
  mkdir -p "$(dirname "$keyfile")"
  age-keygen -o "$keyfile"
  chmod 600 "$keyfile"
  echo ">>> Created $keyfile. Back it up: without it the secrets can't be opened." >&2
fi
admin=$(age-keygen -y "$keyfile")

# 2. host keys (from their SSH keys)
pc=$(ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub)
rpi5=$(ssh-keyscan -p "$RPI5_PORT" -t ed25519 "$RPI5_HOST" 2>/dev/null | ssh-to-age)
[ -n "$rpi5" ] || { echo "failed to get the rpi5 key ($RPI5_HOST:$RPI5_PORT)" >&2; exit 1; }

# 3. .sops.yaml (only keys that aren't filled in yet are substituted)
sed -i "s/age1REPLACE_ME_ADMIN/$admin/; s/age1REPLACE_ME_ZIK_PC/$pc/; s/age1REPLACE_ME_ZIK_RPI5/$rpi5/" .sops.yaml

# 4. mihomo secret: current secret.yaml from rpi5 -> secrets/rpi5/mihomo.yaml (encrypted)
out=secrets/rpi5/mihomo.yaml
if [ -f "$out" ]; then
  echo "$out already exists, skipping"
else
  tmp=$(mktemp)
  trap 'shred -u "$tmp" 2>/dev/null || rm -f "$tmp"' EXIT
  ssh -t -p "$RPI5_PORT" "$RPI5_USER@$RPI5_HOST" \
    'sudo install -m600 -o "$USER" /var/lib/private/mihomo/secret.yaml "$HOME/.mihomo-secret.tmp"'
  scp -P "$RPI5_PORT" "$RPI5_USER@$RPI5_HOST:.mihomo-secret.tmp" "$tmp"
  ssh -p "$RPI5_PORT" "$RPI5_USER@$RPI5_HOST" 'shred -u "$HOME/.mihomo-secret.tmp"'
  mkdir -p secrets/rpi5
  { echo 'mihomo-proxies: |'; sed 's/^/  /' "$tmp"; } > "$out"
  sops --encrypt --in-place "$out"
  git add .sops.yaml "$out"
  echo ">>> Done: $out. To apply on rpi5:"
  echo "    NIX_SSHOPTS='-p $RPI5_PORT' nixos-rebuild switch --flake .#zik-rpi5 --target-host $RPI5_USER@$RPI5_HOST --sudo"
fi

echo
echo "The user password (secrets/zik-pc.yaml) is created separately: see secrets/README.md."
