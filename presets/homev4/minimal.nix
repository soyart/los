# Minimal preset for homev4
# Just the basics: bash, git, helix, lf
#
# Usage:
#   los.homev4.bob = import ./presets/homev4/minimal.nix { inherit lib; };

{ lib
, withLfs ? false
}:

lib.foldl lib.recursiveUpdate { } [
  (import ../../defaults/homev4/bash.nix)
  (import ../../defaults/homev4/git.nix)
  (import ../../defaults/homev4/helix.nix)
  (import ../../defaults/homev4/lf.nix)

  # Override for parameter
  {
    git.withLfs = withLfs;
  }
]
