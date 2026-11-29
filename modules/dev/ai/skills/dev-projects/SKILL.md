---
name: dev-projects
description: The user's projects in development: G3M (a fork of a GameMaker mod manager on PyQt6) and DNDHelper (a port from WPF to Avalonia).
whenToUse: When the topic is G3M, G3MTool, DNDHelper, dnd-gunter, Avalonia, PyQt6, or the Nix packages of these projects.
---

# G3M
- Fork of Y114's "GameMaker Mod Manager": a desktop app on PyQt6, requires Python 3.14 or newer. The user is adding Nix features; they are not the original author.
- Has its own flake (pyproject-nix, flake-parts + flake-file + import-tree structure). Checks: `nix build .#checks.x86_64-linux.pytest -L`. The excluded tests are only those that fail due to the environment (git in the sandbox, file timestamps, focus without a compositor).
- G3MTool (C#, .NET): CLI for the `.g3mpatch` format; packaged for Nix: base package, integration with G3M, then tests.
- Discord Rich Presence fix: the original is Windows-only (named pipe); a branch with a Unix socket is being added.

# DNDHelper (dnd-gunter repository)
- A C# app being ported from WPF to Avalonia (currently 12, due to native Wayland). Built and run via `nix run`.
- Already fixed: DataContext override in `App.axaml.cs` and handling of empty `TextBox.Text`.
- The original WPF version is needed as a reference to restore features lost in the port. For now, static code analysis without building is fine.
