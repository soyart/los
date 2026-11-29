# Sway config module
#
# Note: Sway has system-level effects (pipewire, security, hardware, users.groups)
# that must be handled carefully in homev4 context.

{ lib, config, pkgs, inputs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };

  # Flake self packages
  losPkgs = inputs.self.packages."${pkgs.stdenv.hostPlatform.system}";

  # Import split config files
  wofiCfg = import ./wofi.nix;
  colors = import ./colors.nix;
  scripts = import ./scripts.nix { inherit pkgs; };
  keys = import ./keybindings.nix { inherit (losPkgs) dmenutrackpad; mod = modifier; };
  dwmbar = import ./dwmbar.nix { inherit colors; inherit (losPkgs) dwmbar; };

  # Legacy dotfiles
  unix = inputs.unix;

  modifier = "Mod1";
  wallpaperDefault = "${inputs.self}/assets/wall/scene2.jpg";
in
{
  key = "los/homev4/sway";
  imports = [
    ../root.nix
    ../auth # auth.noPasswordCmds
  ];

  # Per-user
  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.sway = {
      enable = lib.mkEnableOption "Enable los Sway DM";
      wallpaper = lib.mkOption {
        description = "Path to sway background";
        type = lib.types.str;
        default = wallpaperDefault;
        example = "/path/to/some/wallpaper";
      };
      wallpaperLock = lib.mkOption {
        description = "Path to swaylock background";
        type = lib.types.str;
        default = wallpaperDefault;
        example = "/path/to/some/wallpaper";
      };
    };

    config = lib.mkIf config.sway.enable {
      auth.noPasswordCmds = [
        "${scripts.wofipower}"
      ];

      nixosUser.extraGroups = [ "audio" "video" ];

      homeManagerUser = {
        home.packages = [
          pkgs.swayidle
          pkgs.alacritty
          pkgs.wl-clipboard
          pkgs.brightnessctl
          pkgs.lm_sensors
          scripts.dmenu
          scripts.sndctl
          scripts.wofipower
        ];

        home.sessionVariables = {
          WAYLAND = "1";
          XDG_SESSION_TYPE = "wayland";
          XDG_CURRENT_DESKTOP = "sway";
        };

        programs.wofi = wofiCfg;
        programs.swaylock = import ./swaylock.nix {
          inherit colors;
          wallpaper = config.sway.wallpaperLock;
        };

        wayland.windowManager.sway = {
          enable = true;
          config = {
            inherit modifier;
            inherit (keys) modes keybindings;

            startup = [
              {
                command = ''
                  exec swayidle -w timeout 300 'swaylock -f -c 000000' timeout 360 'swaymsg "output * dpms off"' resume 'swaymsg "output * dpms on"' before-sleep 'swaylock'
                '';
                always = true;
              }
            ];

            output."*".bg = "${config.sway.wallpaper} fill";
            terminal = "alacritty";
            gaps = { inner = 6; outer = 6; };
            fonts = { names = [ "Hack" ]; size = 14.0; };

            colors.focused = {
              background = colors.cyan;
              border = colors.magenta;
              childBorder = colors.cyan;
              text = colors.black;
              indicator = colors.white;
            };

            bars = [
              dwmbar.bar
            ];
          };
        };

        home.file = {
          ".config/dwmbar/config.json".text = builtins.toJSON dwmbar.dwmbarConfig;
          ".config/sway-bak" = {
            # Backup sway config files from Arch
            source = "${unix}/dotfiles/linux/.config/sway";
            recursive = true;
          };
        };
      };
    };
  });

  # System-wide (only if ANY user has sway enabled)
  config = lib.mkIf (homev4.anyEnabled config "sway") {
    services.pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
    };

    security = {
      polkit.enable = true;
      rtkit.enable = true;
      pam.services.swaylock = { };
    };

    hardware.graphics.enable = true;
  };
}
