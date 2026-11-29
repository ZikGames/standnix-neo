{ den, ... }:
{
  den.aspects.redlib = {
    includes = [ den.aspects.selfhost ];

    nixos = {
      selfhost.vhosts.redlib.port = 8082;

      services.redlib = {
        enable = true;
        address = "127.0.0.1";
        port = 8082;
        settings = {
          REDLIB_DEFAULT_THEME = "system";
          REDLIB_DEFAULT_FRONT_PAGE = "popular";
          REDLIB_DEFAULT_LAYOUT = "card";
          REDLIB_DEFAULT_SHOW_NSFW = "off";
          REDLIB_DEFAULT_USE_HLS = "on";
          REDLIB_ENABLE_RSS = "on";
          REDLIB_ROBOTS_DISABLE_INDEXING = "on";
        };
      };
    };
  };
}
