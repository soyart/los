{ lib, config, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  types = lib.types;
  # NixOS config, bound before the per-user `config` shadows it
  hostName = config.networking.hostName;
in
{
  key = "los/homev4/git";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ name, config, ... }: {
    options.git = {
      enable = lib.mkEnableOption "Enable los Git";

      withLfs = lib.mkOption {
        description = "Enable Git LFS support";
        type = types.bool;
        default = false;
      };

      username = lib.mkOption {
        description = "Git username";
        type = types.str;
        default = name;
        defaultText = lib.literalExpression "<username>";
      };

      email = lib.mkOption {
        description = "Git email";
        type = types.str;
        default = "${name}@${hostName}";
        defaultText = lib.literalExpression ''"<username>@''${config.networking.hostName}"'';
      };

      editor = {
        package = lib.mkOption {
          description = "Nix package for git $EDITOR program";
          type = types.package;
          default = pkgs.helix;
        };

        binPath = lib.mkOption {
          description = "Path to executable from the derivation root of package";
          type = types.str;
          default = "bin/hx";
        };
      };
    };

    config = lib.mkIf config.git.enable (
      let
        cfg = config.git;
        editor = cfg.editor;
      in
      {
        homeManagerUser = {
          home.sessionVariables = {
            EDITOR = "${editor.package.outPath}/${editor.binPath}";
          };

          programs = {
            ${editor.package.pname}.enable = true;

            git = {
              enable = true;
              signing.format = null; # 26.05
              lfs.enable = cfg.withLfs;
              settings.user = {
                name = cfg.username;
                email = cfg.email;
                push = {
                  autoSetupRemote = true;
                };
              };
            };
          };
        };
      }
    );
  });
}
