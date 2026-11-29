{
  den.aspects.ssh.nixos =
    { ... }:
    {
      programs.ssh.startAgent = true;
      services.openssh = {
        enable = true;
        ports = [ 22 ];
        openFirewall = false;
        settings = {
          PasswordAuthentication = true;
          UseDns = false;
          X11Forwarding = true;
          PermitRootLogin = "prohibit-password";
        };
      };
    };
}
