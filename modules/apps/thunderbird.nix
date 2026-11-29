{
  den.aspects.thunderbird.homeManager =
    { osConfig, ... }:
    let
      focus = osConfig.focus.enable or false;
    in
    {
      programs.thunderbird.enable = !focus;
    };
}
