# Aggregate of all homev4 modules, for importers who want everything.
#
# Each module can also be imported on its own, e.g. ../../modules/homev4/git.
# Importing a module both here and directly is fine: the module system
# evaluates each module once.
#
# Usage in host config:
#   imports = [ ../../modules/homev4 ];
#   los.homev4 = {
#     alice = {
#       languages.go.enable = true;
#       sway.enable = true;
#       firefox.enable = true;
#       packages = with pkgs; [ ripgrep jq ];
#     };
#     bob = {
#       languages.rust.enable = true;
#       git.enable = true;
#     };
#   };

{
  imports = [
    ./alacritty
    ./auth
    ./bash
    ./firefox
    ./fonts
    ./git
    ./helix
    ./languages
    ./lf
    ./packages
    ./sway
    ./vscodium
    ./zsh
  ];
}
