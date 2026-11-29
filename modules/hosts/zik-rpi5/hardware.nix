{ inputs, ... }:
{
  den.aspects.rpi5-hardware.nixos =
    {
      config,
      ...
    }:
    {
      imports = with inputs.nixos-raspberrypi.nixosModules; [
        raspberry-pi-5.base
        raspberry-pi-5.page-size-16k
        raspberry-pi-5.bluetooth
      ];
      boot.tmp.useTmpfs = true;
      hardware.i2c.enable = true;

      system.nixos.tags =
        let
          cfg = config.boot.loader.raspberry-pi;
        in
        [
          "raspberry-pi-${cfg.variant}"
          cfg.bootloader
          config.boot.kernelPackages.kernel.version
        ];

      hardware.raspberry-pi.config = {
        all = {

          options = {
            enable_uart = {
              enable = true;
              value = true;
            };
            uart_2ndstage = {
              enable = true;
              value = true;
            };
          };

          base-dt-params = {

            i2c_arm = {
              enable = true;
              value = "on";
            };

            i2c_arm_baudrate = {
              enable = true;
              value = "100000";
            };

          };

        };
      };

    };
}
