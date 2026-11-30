# standnix

Personal NixOS flake: flake-parts + den (dendritic aspects) + import-tree.
Hosts: `zik-pc` (x86_64 desktop) and `zik-rpi5-sd` (aarch64 SD image, hostName `zik-rpi5`,
LAN gateway).

## Wiring

- Every `modules/**/*.nix` is auto-imported; one file = one `den.aspects.<name>` aspect.
  Directories starting with `_` are skipped by import-tree.
- An aspect may have a `nixos` (system) and a `homeManager` (user) part.
- System aspects are enabled per host in `modules/hosts/<host>/default.nix` under `includes`.
- Desktop home aspects are enabled in `modules/users/zik-desktop.nix`
  (`den.aspects."zik@zik-pc"`), not in `modules/users/zik.nix` — that one holds the shared account.
- The flake only sees files known to git. The checkout is colocated with jj, which snapshots
  the working copy on every command, so a new module is picked up as soon as it is written;
  only files matched by `.gitignore` stay invisible (then `den.aspects.<name>` is undefined).
- `~/standnix` is a symlink to this checkout.

## Generated files — do not hand-edit

| file | source | regenerate |
| --- | --- | --- |
| `flake.nix` | `flake-file.inputs` in `modules/**` | `nix run .#write-flake`, then `nix flake lock` |
| `.gitignore` | `modules/repository/gitignore` | `nix run .#write-files` |
| `.github/workflows/test.yml` | `modules/repository/actions.nix` | `nix run .#render-workflows` |
| `.pre-commit-config.yaml` | `modules/repository/git-hooks.nix` | via the pre-commit hook |

## Checks

- `nix flake check` runs `check-flake-file` (flake.nix in sync with the modules),
  `files:.gitignore` and `pre-commit` (nixfmt, deadnix; statix disabled).
  Hooks are not installed in `.git/hooks`, so this is the real gate.
- Evaluate only: `nix eval --raw .#nixosConfigurations.zik-pc.config.system.build.toplevel.drvPath`
- Build: `nix build .#nixosConfigurations.zik-pc.config.system.build.toplevel`
- Apply: `sudo nixos-rebuild test --flake ~/standnix#zik-pc`, then `switch`.
- No test suite, no devShell, no `nix fmt` output.

## Gateway zik-rpi5

- Flake attribute is `zik-rpi5-sd`; image is
  `.#nixosConfigurations.zik-rpi5-sd.config.system.build.sdImage`.
- aarch64 is emulated via `boot.binfmt.emulatedSystems` (`modules/base/boot.nix`) on the
  FX-6300: native builds are slow.
- Use `scripts/rpi5-deploy.sh status|build|test|boot|switch|rollback|dry|clean|proxy`
  instead of raw rebuilds; `BUILD_ON_PI=1` builds on the Pi. SSH `192.168.1.1:2222`,
  deploy as root.
- Do not build the SD image unless asked: ~1.7 GiB compressed, ~5 GiB raw, heavy on `/`.

## Home cleanup (destructive)

- `home-cleaner` deletes every top-level hidden entry in `/home/zik` at boot except the keep
  list; visible directories are untouched.
- State an app keeps in `~/.<name>` must be declared in `modules/cleanup/keep.nix`
  (`hm`/`sys` helpers, `drop` for caches inside kept dirs), or it will be deleted.
- On `zik-pc` it runs with `dryRun = true` (`modules/hosts/zik-pc/cleanup.nix`); inspect
  `journalctl -u home-cleaner -b`.

## Secrets and hardware

- sops-nix. `secrets/**` are encrypted and `.sops.yaml` lists the age recipients — do not
  print, decrypt or re-encrypt them blindly; the procedure is in `secrets/README.md`.
- Default nixpkgs is unstable; `nixpkgs-2511` is a separate pin used by `ollama` (CUDA) and
  `gmod`. Do not collapse it into the main nixpkgs.
- The FX-6300 has no AVX2: avoid packages combined with flags that require it.
- `config/figura` (avatar data and Lua scripts) and `template.nix` are excluded from
  pre-commit; Figura scripts are not system Lua, do not "fix" their API usage by host Lua.

## Version control (jj)

- The repository is colocated: `.jj/` sits next to `.git/` (excluded via `.git/info/exclude`).
  All history operations go through `jj`, not `git`.
- `jj st`, `jj diff`, `jj log`. The working copy is a commit; `jj commit -m "..."` finalises
  it and starts the next one, `jj describe -m "..."` rewrites the message, `jj new` starts an
  empty change, `jj squash` folds changes into the parent, `jj undo` reverts the last command.
- `master` is a bookmark on the last published commit. Do not move it or run
  `jj git push` unless explicitly asked.
- Identity: jj ignores git config. It reads `~/.config/jj/config.toml`, a symlink to
  `/run/secrets/rendered/jj-config` (rendered from the sops key `git-email` by
  `modules/users/zik-desktop.nix`). Never put the address in the repository.
- One topic per change, English messages.

## Notes

- `modules/dev/ai/skills/*/SKILL.md` are reference notes; `home-sorting`, `deai-code` and
  `decomment` are installed for opencode by `modules/dev/opencode.nix` into
  `~/.config/opencode/skills/<id>/`, the rest are not. See `docs/skills.md`.
- History: one topic per change, English messages; do not push unless explicitly asked.
