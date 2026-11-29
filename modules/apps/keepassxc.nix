{
  den.aspects.keepassxc.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.keepassxc ];
    };

  den.aspects.keepassxc.homeManager = {
    programs.git-credential-keepassxc = {
      enable = true;
      hosts = [ "https://github.com" ];
    };
    programs.keepassxc = {
      enable = true;
      autostart = true;
      settings = {
        Browser.Enabled = true;

        GUI = {
          AdvancedSettings = true;
          ApplicationTheme = "dark";
          CompactMode = true;
          HidePasswords = true;
        };

        FdoSecrets.Enabled = true;
        SSHAgent.Enabled = true;
      };
    };
    xdg.autostart.enable = true;
  };
}
