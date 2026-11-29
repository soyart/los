{ lib, config, ... }:

let
  homev2 = import ../lib.nix { inherit lib; };
in
{
  config.home-manager.users = homev2.mkConfigPerUser config (username: userCfg: {
    home.packages = userCfg.packages;
  });
}
