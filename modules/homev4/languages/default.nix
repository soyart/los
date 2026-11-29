{ lib, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };

  mappings = {
    go = with pkgs; [
      go
      gopls
      gcc
    ];

    rust = with pkgs; [
      cargo
      rustfmt
      rust-analyzer
    ];
  };
in
{
  key = "los/homev4/languages";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.languages = lib.mkOption {
      description = ''
        Programming languages to be made available to the user's shell.
      '';
      type = lib.types.attrsOf (lib.types.submodule {
        options.enable = lib.mkEnableOption "Enable this language for the user";
      });
      default = { };
    };

    config.homeManagerUser.home.packages =
      let
        enabledLangs = lib.filterAttrs (name: lang: lang.enable) config.languages;
      in
      lib.flatten (lib.mapAttrsToList (name: _: mappings.${name} or [ ]) enabledLangs);
  });
}
