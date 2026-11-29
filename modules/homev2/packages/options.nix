{ lib, ... }:

{
  options.packages = lib.mkOption {
    description = ''
      Extra packages installed for this user via Home Manager (home.packages).
    '';
    type = lib.types.listOf lib.types.package;
    default = [ ];
    example = lib.literalExpression "with pkgs; [ ripgrep jq ]";
  };
}
