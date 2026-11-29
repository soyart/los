{ lib, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
in
{
  key = "los/homev4/packages";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.packages = lib.mkOption {
      description = ''
        Extra packages installed for this user via Home Manager (home.packages).
      '';
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "with pkgs; [ ripgrep jq ]";
    };

    config.homeManagerUser.home.packages = config.packages;
  });
}
