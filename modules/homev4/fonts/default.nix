{ lib, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  types = lib.types;
in
{
  key = "los/homev4/fonts";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.fonts = {
      enable = lib.mkEnableOption "Install fonts for GUI";

      packages = lib.mkOption {
        description = "Normal TTF fonts";
        type = types.listOf types.package;
        default = with pkgs; [
          hack-font
          inconsolata
          liberation_ttf
          tlwg
          nerd-fonts.hack
        ];
        example = with pkgs; [
          inconsolata
          liberation_ttf
        ];
      };

      defaults = lib.mkOption {
        description = "Default font names for each typeface family";
        type = types.nullOr (types.attrsOf (types.listOf types.str));
        default = { };
        example = {
          serif = [ "Ubuntu" ];
          sansSerif = [ "Liberation" "Noto" ];
          monospace = [ "Hack" ];
        };
      };
    };

    config = lib.mkIf config.fonts.enable {
      homeManagerUser = {
        home.packages = config.fonts.packages;
        fonts = {
          fontconfig = lib.mkIf (config.fonts.defaults != null) {
            enable = true;
            defaultFonts = config.fonts.defaults;
          };
        };
      };
    };
  });
}
