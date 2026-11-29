# Sway developer preset for homev4
# A complete development environment with Sway, Firefox, VSCodium, and dev tools
#
# Usage:
#   los.homev4.username_1 = import ./presets/homev4/sway-dev.nix {
#     inherit lib pkgs;
#     withRust = true;
#     withGo = true;
#   };

{ lib
, inputs
, pkgs
, withRust ? true
, withGo ? true
, withLfs ? false
, doas ? true
, sudo ? false
}:

lib.foldl lib.recursiveUpdate { } [
  (import ../../defaults/homev4/auth.nix { inherit doas sudo; })
  (import ../../defaults/homev4/bash.nix)
  (import ../../defaults/homev4/alacritty.nix)
  (import ../../defaults/homev4/sway.nix { inherit inputs; })
  (import ../../defaults/homev4/fonts.nix { inherit pkgs; })
  (import ../../defaults/homev4/firefox.nix)
  (import ../../defaults/homev4/helix.nix)
  (import ../../defaults/homev4/vscodium.nix)
  (import ../../defaults/homev4/lf.nix)
  (import ../../defaults/homev4/git.nix)
  (import ../../defaults/homev4/languages.nix)

  # Overrides for parameters
  {
    git.withLfs = withLfs;
    languages.go.enable = withGo;
    languages.rust.enable = withRust;
  }
]
