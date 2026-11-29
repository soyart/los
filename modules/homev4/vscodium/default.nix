{ lib, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  nixd = "${pkgs.nixd}/bin/nixd";
  nixfmt = "${pkgs.nixpkgs-fmt}/bin/nixpkgs-fmt";
in
{
  key = "los/homev4/vscodium";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.vscodium = {
      enable = lib.mkEnableOption "Enable VSCodium module, with Nix support";
      fhs = lib.mkEnableOption "Use FHS-compatible VSCodium package";
      extensions = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = with pkgs.vscode-extensions; [
          golang.go
          jnoortheen.nix-ide
          rust-lang.rust-analyzer
        ];
        example = "with pkgs.vscode-extensions; [ golang.go jnoortheen.nix-ide rust-lang.rust-analyzer ]";
      };
    };

    config = lib.mkIf config.vscodium.enable {
      homeManagerUser.programs.vscodium = {
        enable = true;
        package =
          if config.vscodium.fhs
          then pkgs.vscodium.fhs
          else pkgs.vscodium;

        profiles.default = {
          extensions = config.vscodium.extensions;
          userSettings = {
            nix = {
              enableLanguageServer = true;
              serverPath = nixd;
              formatterPath = nixfmt;
              formatOnSave = true;
            };
          };
        };
      };
    };
  });
}
