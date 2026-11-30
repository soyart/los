{
  description = "NixOS configuration";

  outputs =
    { flake-parts, ... }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        ./ci/flake-module.nix
        ./hosts/flake-module.nix
      ];

      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      perSystem =
        { pkgs, ... }:
        {
          # Run `nix fmt -- .` from the repo root (plain `nix fmt` passes no paths)
          formatter = pkgs.nixpkgs-fmt;

          packages = {
            dwmbar = pkgs.buildGoModule {
              pname = "dwmbar";
              version = "0.1.0";
              src = pkgs.fetchFromGitHub {
                owner = "soyart";
                repo = "dwmbar";
                rev = "9621a74f97d0da614d85f87b280aed101b8a6ee0";
                sha256 = "sha256-4pyPqJ+Uy9yL2iXgLxTmXhws80ptHprQDWRA9hiGUis=";
              };
              vendorHash = "sha256-m0aKlZ077lCzVtMbe+/SuBqaxMU4bWN6oU72DenYnRU=";
            };
            dmenutrackpad = pkgs.buildGoModule {
              pname = "dmenutrackpad";
              version = "0.1.0";
              src = ./src/dmenutrackpad;
              vendorHash = null;
            };
          };
        };
    };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence.url = "github:nix-community/impermanence";
    nixos-hardware.url = "github:nixos/nixos-hardware/master";
    flake-parts.url = "github:hercules-ci/flake-parts";
    nix-gitlab-ci.url = "gitlab:TECHNOFAB/nix-gitlab-ci/3.1.2?dir=lib";

    unix = {
      # Not a flake
      type = "gitlab";
      owner = "artnoi";
      repo = "unix";
      ref = "master";
      flake = false;
    };
  };

  nixConfig = { };
}
