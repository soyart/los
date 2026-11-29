# Root of los.homev4: per-user configuration keyed by username.
#
# Every homev4 module imports this file. It's a path import, so the module
# system evaluates it once no matter how many modules import it.
#
# Each homev4 module extends the per-user submodule with lib.mkUserModule,
# and the module system merges all the `attrsOf (submodule ...)` declarations.
#
# Besides the default and description, this root declares two per-user
# options that homev4 modules write to, and passes them on to NixOS:
#
#   los.homev4.<username>.homeManagerUser -> home-manager.users.<username>
#   los.homev4.<username>.nixosUser       -> users.users.<username>

{ lib, config, ... }:

let
  # Wraps a deferredModule value as a module definition for an
  # attrsOf-submodule option. It must be a function: types.submodule
  # (users.users) reads an attrset definition as config only, so `imports`
  # in it would be taken for an option.
  passTo = module: { ... }: { imports = [ module ]; };
in
{
  options.los.homev4 = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        homeManagerUser = lib.mkOption {
          type = lib.types.deferredModule;
          default = { };
          description = "Home Manager config for this user, passed to home-manager.users.<username>";
        };

        nixosUser = lib.mkOption {
          type = lib.types.deferredModule;
          default = { };
          description = "NixOS user config for this user, passed to users.users.<username>";
        };
      };
    });
    default = { };
    description = "Per-user los configuration, keyed by username";
  };

  config = {
    home-manager.users = lib.mapAttrs (username: userCfg: passTo userCfg.homeManagerUser) config.los.homev4;
    users.users = lib.mapAttrs (username: userCfg: passTo userCfg.nixosUser) config.los.homev4;
  };
}
