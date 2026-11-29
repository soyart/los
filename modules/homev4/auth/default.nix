# Per-user privilege escalation (los.homev4.<username>.auth): exactly one of
# auth.doas or auth.sudo per user.
#
# Other homev4 modules grant password-less commands by setting the per-user
# auth.noPasswordCmds from their own per-user module, e.g. sway:
#
#   options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
#     config.auth.noPasswordCmds = lib.mkIf config.sway.enable [ "${wofipower}" ];
#   });
#
# Such modules must import this module.

{ lib, config, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };

  allUsers = config.los.homev4;

  doasUsers = lib.filterAttrs (username: userCfg: userCfg.auth.doas.enable) allUsers;
  sudoUsers = lib.filterAttrs (username: userCfg: userCfg.auth.sudo.enable) allUsers;

  anyUsesDoas = doasUsers != { };
  anyUsesSudo = sudoUsers != { };

  # Turns each user's auth.noPasswordCmds into rules for the user's auth method
  noPasswordRules = users: mkRule:
    lib.concatLists (lib.mapAttrsToList
      (username: userCfg: map (mkRule username userCfg) userCfg.auth.noPasswordCmds)
      users);

in
{
  key = "los/homev4/auth";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule {
    options.auth = {
      doas = {
        enable = lib.mkEnableOption "Enable doas for this user";
        keepEnv = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Pass environment variables to the child process";
        };
        persist = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Don't ask for password again for some time after successful authentication";
        };
      };

      sudo = {
        enable = lib.mkEnableOption "Enable sudo for this user";
      };

      noPasswordCmds = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Commands (store paths) this user can run without a password via their chosen auth method";
      };
    };
  };

  # Rules span all users, so auth is system-wide config only
  config = {
    assertions = lib.mapAttrsToList
      (username: userCfg: {
        assertion = userCfg.auth.doas.enable != userCfg.auth.sudo.enable;
        message = "los.homev4.${username}.auth: exactly one of doas.enable or sudo.enable must be true";
      })
      allUsers;

    security.doas = lib.mkIf anyUsesDoas {
      enable = true;
      extraRules =
        (lib.mapAttrsToList
          (username: userCfg: {
            users = [ username ];
            keepEnv = userCfg.auth.doas.keepEnv;
            persist = userCfg.auth.doas.persist;
          })
          doasUsers)
        ++
        (noPasswordRules doasUsers (username: userCfg: cmd: {
          users = [ username ];
          inherit cmd;
          noPass = true;
          persist = false;
          keepEnv = userCfg.auth.doas.keepEnv;
        }));
    };

    security.sudo = {
      enable = anyUsesSudo;
      extraRules = lib.mkIf anyUsesSudo (
        noPasswordRules sudoUsers (username: userCfg: cmd: {
          users = [ username ];
          commands = [{
            command = cmd;
            options = [ "NOPASSWD" ];
          }];
        })
      );
    };

    environment.systemPackages = lib.mkIf anyUsesDoas [
      pkgs.doas-sudo-shim
    ];
  };
}
