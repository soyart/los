# Composable preset for development languages
#
# Usage in host config:
#   imports = [ ../../modules/homev4 ];
#   los.homev4 = {
#     username_1 = lib.mkMerge [
#       (import ../../presets/homev4/devel.nix { inherit lib; withGo = true; withRust = true; })
#     ];
#   };

{ lib
, withGo ? true
, withRust ? true
}:

lib.recursiveUpdate
  (import ../../defaults/homev4/languages.nix)
{
  languages.go.enable = withGo;
  languages.rust.enable = withRust;
}
