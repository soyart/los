{ lib, inputs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  prompt = "${inputs.unix}/dotfiles/pkg/shell/.config/shell/prompt/prompt-standalone.bash";
in
{
  key = "los/homev4/bash";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.bash = {
      enable = lib.mkEnableOption "Enable Bash shell with los defaults";
    };

    config = lib.mkIf config.bash.enable {
      homeManagerUser.programs.bash = {
        enable = true;
        enableCompletion = true;

        historyControl = [ "ignoreboth" ];
        historyFile = null;
        historySize = 256;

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

        initExtra = ''
          . ${prompt};
        '';
      };
    };
  });
}
