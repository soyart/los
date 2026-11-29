# Library functions for homev4 modules
#
# A homev4 module is a normal NixOS module. It can be imported directly
# (e.g. modules/homev4/git) or via the modules/homev4 aggregate.
#
# Per-user config goes in the per-user module (mkUserModule), which can set:
#   - this user's los.homev4 options, including other modules' options
#   - homeManagerUser.*, passed to home-manager.users.<username>
#   - nixosUser.*, passed to users.users.<username>
#
# System-wide NixOS config goes in the module's own `config`.
#
# Usage:
#   { lib, config, pkgs, ... }:
#
#   let
#     homev4 = import ../lib.nix { inherit lib; };
#   in
#   {
#     key = "los/homev4/foo";
#     imports = [ ../root.nix ];
#
#     # Per-user: los.homev4.<username>.foo
#     options.los.homev4 = homev4.mkUserModule ({ name, config, ... }: {
#       options.foo = {
#         enable = lib.mkEnableOption "foo";
#         greeting = lib.mkOption {
#           type = lib.types.str;
#           default = "hello ${name}"; # name is the username
#         };
#       };
#
#       # config is this user's los.homev4.<username>
#       config = lib.mkIf config.foo.enable {
#         nixosUser.extraGroups = [ "foo" ];
#         homeManagerUser.home.packages = [ pkgs.foo ];
#       };
#     });
#
#     # System-wide
#     config = lib.mkIf (homev4.anyEnabled config "foo") {
#       services.foo.enable = true;
#     };
#   }

{ lib }:

rec {
  # Extend los.homev4.<username> with a per-user module.
  #
  # The module gets args `name` (the username) and `config` (that user's
  # los.homev4 config). It can declare options and set config of this user.
  #
  # Use outer NixOS module args (pkgs, inputs, config) via lexical scope.
  # Mind that the per-user `config` arg shadows the NixOS `config`, so bind
  # what you need from the NixOS config before it, e.g.
  #   let hostName = config.networking.hostName; in
  #
  # Args:
  #   module: The per-user module
  #
  # Returns: option declaration for options.los.homev4
  #
  # Example:
  #   options.los.homev4 = mkUserModule ({ config, ... }: {
  #     options.zsh.enable = lib.mkEnableOption "zsh";
  #     config = lib.mkIf config.zsh.enable {
  #       nixosUser.shell = pkgs.zsh;
  #     };
  #   });
  mkUserModule = module: lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule module);
  };

  # Check if ANY user has a specific module enabled
  #
  # Args:
  #   config: The full NixOS config
  #   module: The module name to check
  #
  # Returns: boolean
  #
  # Example:
  #   lib.mkIf (anyEnabled config "firefox") { environment.pathsToLink = [...]; }
  anyEnabled = config: module:
    getEnabledUsers config module != { };

  # Get attrset of users who have a specific module enabled
  #
  # Args:
  #   config: The full NixOS config
  #   module: The module name to filter by
  #
  # Returns: attrset of filtered users
  #
  # Example:
  #   lib.mapAttrsToList (username: userCfg: ...) (getEnabledUsers config "sway")
  getEnabledUsers = config: module:
    lib.filterAttrs
      (username: userCfg: userCfg.${module}.enable)
      config.los.homev4;
}
