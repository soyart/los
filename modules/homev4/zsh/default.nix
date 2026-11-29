{ lib, pkgs, config, inputs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  prompt = "${inputs.unix}/dotfiles/pkg/shell/.config/shell/prompt/prompt.zsh";
  promptGit = "${inputs.unix}/dotfiles/pkg/shell/.config/shell/prompt/prompt-git.sh";
in
{
  key = "los/homev4/zsh";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.zsh = {
      enable = lib.mkEnableOption "Enable ZSh shell with los defaults";
    };

    config = lib.mkIf config.zsh.enable {
      nixosUser.shell = pkgs.zsh;

      # HomeManager defines actual Zsh config
      homeManagerUser.programs.zsh = {
        enable = true;
        enableCompletion = true;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;

        history.size = 256;

        shellAliases = {
          ".." = "cd ..";
          "c" = "clear";
          "e" = "exit";
          "g" = "git";
          "ga" = "git add";
          "gc" = "git commit";
          "gs" = "git status";
          "gp" = "git push";
          "h" = "hx";
        };

        initContent = ''
          . ${promptGit};
          . ${prompt};
        '';
      };
    };
  });

  # NixOS system config for availability
  config = lib.mkIf (homev4.anyEnabled config "zsh") {
    programs.zsh.enable = true;
  };
}
