# Skills for the agent

Config: `modules/dev/opencode.nix`, aspect `opencode` (desktop only).
Sources: `modules/dev/ai/skills/<id>/SKILL.md`.

## How a skill reaches opencode

`xdg.configFile."opencode/skills/<id>/SKILL.md"` copies the file from the store to
`~/.config/opencode/skills/<id>/SKILL.md`, which opencode scans at start. The ID is
the directory name, not `name`; the `name` field is only a display label.

A skill is offered to the model only when its frontmatter has a `description`.
Without one the file is still a valid skill but stays invisible, which is why every
file here starts with `---`. The body is not put into the prompt until the skill is
loaded; loading by hand is `@<id>` in the prompt.

Changing a skill means editing the source and running
`sudo nixos-rebuild test --flake ~/standnix#zik-pc`, then restarting opencode: the
file under `~/.config/opencode/skills/` is a store symlink.

## Installed

| ID | What it is for |
| --- | --- |
| `home-sorting` | tidy `/home` and the Windows disk: inventory, plan, backup, only then changes |
| `deai-code` | remove signs of AI-generated code: over-engineering, duplicated blocks, phantom edge cases, comment noise |
| `decomment` | strip comment slop: restated signatures, robotic banners, narrated asides |

Reference notes only, not copied to `~/.config/opencode/skills/`: `dev-projects`
(G3M, DNDHelper), `local-models` (which local models suit this PC),
`standnix-nixos` (how this flake is organised).

## decomment

Rules, in short: remove comments that repeat the signature, dividers such as
`// === PHASE 2 ===`, and conversational asides left during generation. Keep license
headers, load-bearing directives (`eslint-disable-next-line`, `@ts-ignore`, compiler
flags) and TODOs that are actually tracked.

Workflow: scan the paths, show the exact lines to remove as a diff, wait for
confirmation, then edit. Nothing is deleted before the diff is shown.

The `Invocations` section of the skill lists `agent-guard decomment --check` and
`--fix`. There is no `agent-guard` binary on the system and nothing in this
repository provides one, so those two lines describe a tool that does not exist yet;
the workflow itself needs only the agent and `jj diff`.
