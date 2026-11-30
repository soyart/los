# Aggregate of all homev4 modules, for importers who want everything.
#
# Imports every subdirectory of modules/homev4: each one is a homev4 module.
# Each module can also be imported on its own, e.g. ../../modules/homev4/git.
# Importing a module both here and directly is fine: the module system
# evaluates each module once.
#
# Usage in host config:
#   imports = [ ../../modules/homev4 ];
#   los.homev4 = {
#     alice = {
#       auth.doas.enable = true;
#       languages.go.enable = true;
#       sway.enable = true;
#       firefox.enable = true;
#       packages = with pkgs; [ ripgrep jq ];
#     };
#     bob = {
#       auth.sudo.enable = true;
#       languages.rust.enable = true;
#       git.enable = true;
#     };
#   };

let
  entries = builtins.readDir ./.;
  moduleDirs = builtins.filter (name: entries.${name} == "directory") (builtins.attrNames entries);
in
{
  imports = map (name: ./${name}) moduleDirs;
}
