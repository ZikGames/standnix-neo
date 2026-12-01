# zik-pc: the desktop

AMD FX-6300 (no AVX2), GTX 1060 3 GB, 16 GB RAM, KDE on Wayland.
`/` is ext4 on a small SSD, `/home` is btrfs on a separate disk.

## DNS

`modules/hosts/zik-pc/networking.nix` points the machine at
`192.168.1.1` — Pi-hole on the gateway, which forwards to unbound. The
`dnscrypt` aspect overrides that with `::1` and encrypted DNS; the plain
address stays as the fallback when dnscrypt is off.

Hostname and nameservers live in their own aspect rather than in the shared
`networking` one, so the shared module keeps working on a network that is not
this one.

## /win and the NTFS volume

`/win` is the Windows partition. Windows leaves it flagged dirty after fast
startup or hibernation, `ntfsck` refuses to check it, and the mount fails.
Hence:

```nix
options = [ "nofail" "noauto" ];
noCheck = true;
```

Nothing references `/win`, so it stays out of the boot transaction and is
mounted by hand when needed.

A leftover `win.mount` runtime unit from a previous mount can abort the tail
of `switch-to-configuration`; it disappears at reboot.

## Home directory

`home-cleaner` runs with `dryRun = true` here: it reports what it would delete
and deletes nothing. What is kept is declared in `modules/cleanup/keep.nix`.

## Local models

`ollama` stays at 0.21.1 from the `nixpkgs-2511` pin, because that is the
revision built with CUDA for this card. Models that need a 0.4x server —
`gemma4`, `lfm3` — cannot run here and fail with "requires a newer version of
Ollama". The GTX 1060 has 3 GB, so `qwen3:1.7b` fits with a small context and
`qwen3:4b` only with a reduced one.
