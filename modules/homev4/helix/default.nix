{ lib, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
in
{
  key = "los/homev4/helix";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.helix = {
      enable = lib.mkEnableOption "Enable Helix editor from los";
      langServers = lib.mkOption {
        description = "List of LSP Nix packages only available to Helix";
        type = lib.types.listOf lib.types.package;
        default = [ ];
      };
    };

    config = lib.mkIf config.helix.enable {
      homeManagerUser.programs.helix = {
        enable = true;

        extraPackages = lib.mkIf (builtins.length config.helix.langServers != 0)
          config.helix.langServers;

        settings = {
          theme = "catppuccin_macchiato";
          editor = import ./editor.nix;
          keys = import ./keys.nix;
        };

        languages = import ./languages.nix pkgs;
      };
    };
  });
}
