#!/usr/bin/env bash
# Safe update of rpi5 (SD-card installation) from a PC via nh: build -> test -> boot/switch.
#   ./scripts/rpi5-deploy.sh status     what's currently running on rpi5 (check BEFORE updating and AFTER test)
#   ./scripts/rpi5-deploy.sh build      only build the system on the PC, without touching anything
#   ./scripts/rpi5-deploy.sh test       build, copy and apply WITHOUT writing to the bootloader (a reboot will restore the previous one)
#   ./scripts/rpi5-deploy.sh boot       write to the bootloader, applies after reboot (without rebooting now)
#   ./scripts/rpi5-deploy.sh switch     apply now and write to the bootloader (after a successful test)
#   ./scripts/rpi5-deploy.sh reboot     reboot rpi5
#   ./scripts/rpi5-deploy.sh rollback   return to the previous generation
#   ./scripts/rpi5-deploy.sh dry        what will need to be BUILT (rather than downloaded from the cache): if more than a couple dozen, the cache has a problem
#   ./scripts/rpi5-deploy.sh clean      free up space on the SD card (generations older than 7 days)
#   ./scripts/rpi5-deploy.sh proxy      nix-daemon on rpi5 fetches packages via the local mihomo (until reboot)
# BUILD_ON_PI=1 ./scripts/rpi5-deploy.sh test   build on the rpi5 itself (it downloads ready-made packages from the cache, no qemu on the PC needed)
# Overrides: RPI5_HOST=192.168.1.1 RPI5_PORT=2222 RPI5_USER=zik RPI5_DEPLOY_USER=root RPI5_CONFIG=zik-rpi5-sd
set -euo pipefail

HOST="${RPI5_HOST:-192.168.1.1}"
PORT="${RPI5_PORT:-2222}"
USER_="${RPI5_USER:-zik}"
DEPLOY_USER="${RPI5_DEPLOY_USER:-root}"
CFG="${RPI5_CONFIG:-zik-rpi5-sd}"
TARGET="$USER_@$HOST"
DEPLOY_TARGET="$DEPLOY_USER@$HOST"
export NIX_SSHOPTS="-p $PORT"

cd "$(dirname "$(readlink -f "$0")")/.."

remote() { ssh -p "$PORT" "$TARGET" "$@"; }

# The nixos-raspberrypi cache belongs to the gateway, but local aarch64 builds
# on zik-pc still want it. Passed per command instead of living in the system
# config, where it made every unrelated build query a cache that answers 404.
RPI_NIX_CONFIG='extra-substituters = https://nixos-raspberrypi.cachix.org
extra-trusted-public-keys = nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI='

case "${1:-}" in
  status)
    remote 'echo "== generation:"; readlink /run/current-system; echo; echo "== space on /:"; df -h / | tail -1; echo
            echo "== time:"; timedatectl; echo
            echo "== addresses:"; ip -br a; echo; echo "== failed services:"; systemctl --failed --no-legend || true; echo
            echo "== listening ports (DNS, DHCP, web, mihomo):"; sudo ss -lntup | grep -E ":(53|67|80|443|2222|7890|9091|22000) " || true'
    ;;
  build)
    NIX_CONFIG="$RPI_NIX_CONFIG" nix build ".#nixosConfigurations.$CFG.config.system.build.toplevel" --no-link --print-out-paths
    ;;
  dry)
    NIX_CONFIG="$RPI_NIX_CONFIG" nix build ".#nixosConfigurations.$CFG.config.system.build.toplevel" --dry-run 2>&1 | tail -80
    ;;
  proxy)
    ssh -p "$PORT" -t "$TARGET" 'sudo mkdir -p /run/systemd/system/nix-daemon.service.d &&
      printf "[Service]\nEnvironment=\"http_proxy=http://127.0.0.1:7890\"\nEnvironment=\"https_proxy=http://127.0.0.1:7890\"\n" |
      sudo tee /run/systemd/system/nix-daemon.service.d/proxy.conf >/dev/null &&
      sudo systemctl daemon-reload && sudo systemctl restart nix-daemon && echo "nix-daemon on rpi5 now fetches via mihomo (until reboot)"'
    ;;
  test|switch|boot)
    extra=()
    [ -n "${BUILD_ON_PI:-}" ] && extra+=(--build-host "$DEPLOY_TARGET")
    NIX_CONFIG="$RPI_NIX_CONFIG" nh os "$1" . -H "$CFG" --target-host "$DEPLOY_TARGET" "${extra[@]}"
    [ "$1" = boot ] && echo ">>> Written to the bootloader. Will apply after: $0 reboot"
    ;;
  reboot)
    ssh -p "$PORT" -t "$TARGET" 'sudo systemctl reboot' || true
    ;;
  rollback)
    ssh -p "$PORT" -t "$TARGET" 'sudo nixos-rebuild switch --rollback'
    ;;
  clean)
    ssh -p "$PORT" -t "$TARGET" 'sudo nix-collect-garbage --delete-older-than 7d && df -h / | tail -1'
    ;;
  *)
    sed -n '2,13p' "$0"
    exit 1
    ;;
esac
