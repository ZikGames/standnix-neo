---
name: standnix-nixos
description: How the user's NixOS config (~/standnix repository) is organized and how to add an app, enable a service, or fix a build in it.
whenToUse: When asked to change the system, add or remove a program, explain the config, or debug a nixos-rebuild error.
---

# Layout of ~/standnix

The config is written in den (aspects). All `.nix` files in `modules/` are picked up automatically (import-tree); no ordering or imports are needed. Directories starting with `_` are skipped.

Folders in `modules/`:
- `core/`: den and flake-file setup, state versions (don't change).
- `hosts/`: flake hosts `zik-pc` and `zik-rpi5-sd` (hostName `zik-rpi5`); each host's list of aspects is in `hosts/<host>/default.nix` (`includes`).
- `users/zik.nix`: the shared account aspect; `users/zik-desktop.nix`: home aspects of the desktop user (`den.aspects."zik@zik-pc"`).
- `base/`: basics (nix settings, shell, locale, network, ssh, audio, nvidia, boot, sops, nh, flatpak).
- `desktop/`, `gaming/`, `apps/`, `dev/`, `net/`, `servers/`, `tui/`: aspects by purpose.
- `pkgs/`: custom packages. `cleanup/`: keep list for the hidden-file cleanup in `~`. `repository/`: git-hooks, CI, generated files.

An aspect looks like this:
```nix
{
  den.aspects.name.nixos = { pkgs, ... }: { environment.systemPackages = [ pkgs.htop ]; };
  den.aspects.name.homeManager = { pkgs, ... }: { home.packages = [ pkgs.btop ]; };
}
```
`nixos` is the system part; `homeManager` is the user part.

# How to add a program
1. Create `modules/apps/<name>.nix` with an aspect.
2. Add the system part to `includes` in `modules/hosts/zik-pc/default.nix`, and the home part to `includes` in `modules/users/zik-desktop.nix`. An aspect with both parts goes into both lists.
3. Program data in hidden folders in `~` must be declared in `modules/cleanup/keep.nix`, otherwise cleanup will delete it.
4. New files need no `git add`: the checkout is colocated with jj, which snapshots the working copy on every command, so the flake sees them at once. Only `.gitignore`d files stay invisible.
5. `flake.nix`, `.gitignore`, `.pre-commit-config.yaml` and the CI workflow are generated; see `AGENTS.md` at the repo root for how to regenerate them.
6. History is jj, not git: `jj st`, `jj diff`, `jj commit -m "..."`, `jj describe -m "..."`. The identity comes from `~/.config/jj/config.toml` → `/run/secrets/rendered/jj-config`; never put the address in the repo. Do not move the `master` bookmark or push unless asked.

# Verification
- Check: `nix flake check ~/standnix` (evaluation of both hosts, generated-file drift, nixfmt/deadnix).
- Build without applying: `nix build ~/standnix#nixosConfigurations.zik-pc.config.system.build.toplevel`.
- Apply temporarily: `sudo nixos-rebuild test --flake ~/standnix#zik-pc`; permanently: `switch`.
- The gateway is `zik-rpi5-sd`, not `zik-rpi5`; use `scripts/rpi5-deploy.sh` (`BUILD_ON_PI=1` builds on the Pi).
- On error: read the last lines of the output, add `--show-trace`, look for the file name and line number.
- Don't open or print secrets (`secrets/*.yaml`): these are encrypted sops files.
