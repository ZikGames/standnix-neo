{
  den,
  ...
}:
{
  # Common base layer for all hosts: things that don't depend on hardware.
  # Host-specific stuff (network, sound, bootloader, GPU) stays in the host aspects.
  den.aspects.base.includes = with den.aspects; [
    settings
    nix-settings
    nix-ld
    shell
  ];
}
