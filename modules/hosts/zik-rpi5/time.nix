{
  ...
}:
{
  # The Raspberry Pi 5 has no RTC battery: without network after shutdown, the clock
  # resets to the kernel build date. The service saves the time on stop
  # and restores it at early boot, before the network is up.
  den.aspects.rpi5-clock.nixos =
    { pkgs, ... }:
    let
      coreutils = pkgs.coreutils;
      restore = pkgs.writeShellScript "rpi5-restore-clock" ''
        set -eu
        file=/var/lib/rpi5-clock/epoch
        [ -s "$file" ] || exit 0
        saved=$(cat "$file")
        now=$(${coreutils}/bin/date +%s)
        if [ "$saved" -gt "$now" ]; then
          ${coreutils}/bin/date -s "@$saved"
        fi
      '';
      save = pkgs.writeShellScript "rpi5-save-clock" ''
        set -eu
        dir=/var/lib/rpi5-clock
        mkdir -p "$dir"
        ${coreutils}/bin/date +%s > "$dir/epoch.new"
        mv "$dir/epoch.new" "$dir/epoch"
      '';
    in
    {
      systemd.services.rpi5-clock = {
        description = "Saving and restoring time without RTC";
        wantedBy = [ "sysinit.target" ];
        before = [
          "sysinit.target"
          "shutdown.target"
          "time-sync.target"
        ];
        after = [ "local-fs.target" ];
        unitConfig.DefaultDependencies = false;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          StateDirectory = "rpi5-clock";
          ExecStart = restore;
          ExecStop = save;
        };
      };
    };
}
