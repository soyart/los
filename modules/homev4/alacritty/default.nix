{ lib, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
in
{
  key = "los/homev4/alacritty";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.alacritty = {
      enable = lib.mkEnableOption "Enable Alacritty terminal";
    };

    config = lib.mkIf config.alacritty.enable {
      homeManagerUser.programs.alacritty = {
        enable = true;

        settings = {
          env.TERM = "xterm-256color";
          keyboard.bindings = [
            {
              action = "Copy";
              key = "C";
              mods = "Command";
            }
            {
              action = "Paste";
              key = "V";
              mods = "Command";
            }
          ];

          window = {
            option_as_alt = "Both";
            padding = {
              x = 4;
              y = 4;
            };
          };

          cursor.style.blinking = "Always";

          font = let fontFamily = "Hack"; in {
            offset = {
              x = 0;
              y = 0;
            };
            normal = {
              family = fontFamily;
              style = "Regular";
            };
            bold = {
              family = fontFamily;
              style = "Bold";
            };
            bold_italic = {
              family = fontFamily;
              style = "Bold Italic";
            };
            italic = {
              family = fontFamily;
              style = "Italic";
            };
          };
        };
      };
    };
  });
}
