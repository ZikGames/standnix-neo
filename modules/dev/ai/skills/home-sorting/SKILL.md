---
name: home-sorting
description: How to safely tidy up the home directory and Windows data: first an inventory, then a migration plan, a backup, and only then changes.
whenToUse: When asked to clean, sort, or go through /home, ~/, or the Windows disk (/win), find duplicates and unneeded files.
---

# Workflow (strictly step by step)
1. Inventory, read-only: sizes (`du -xh --max-depth=1`), file types, duplicates. Change nothing. Show the result as a table.
2. Migration plan: a "what / from where / to where / why" table. Wait for the user's consent on each item.
3. Back up whatever will be moved (a copy to another disk or an archive).
4. Make changes in small batches, checking the result after each. Always show the list before `rm`.

# What not to touch without explicit permission
- Hidden files and folders in `~` (starting with a dot): they are managed by the home-cleaner service and NixOS aspects.
- `~/standnix` (system config), `~/.ssh`, `~/.gnupg`.
- `~/shared`: shared Syncthing folder, the source of truth on the PC. Don't rename or delete files inside without asking.
- Game data: `~/games`, Steam (`~/.local/share/Steam`), `~/Zomboid`, `~/.local/share/GSC Game World` (this is OpenXRay, 15 GB; it's needed).
- The Windows disk is mounted at `/win` (NTFS, permissions differ from Linux): only copy and verify there; don't move system folders.

# Tips
- Visible folders in `~`: games, programs, Documents, Downloads, etc. Propose new categories rather than creating them yourself.
- The target structure is the one already in `~/Documents`: `archives`, `docs`, `firmware`, `games`, `mods`, `servers`, `tech`, `tools`, `oldwindowsslop`. Sort into an existing category; a new one needs the user's agreement.
- You can free up space on `/home` using caches, but that's done by home-cleaner, not you.
