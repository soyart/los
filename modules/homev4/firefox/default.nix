{ lib, config, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  # Read pipewire status from NixOS config directly
  pipewireEnabled = config.services.pipewire.enable;
in
{
  key = "los/homev4/firefox";
  imports = [ ../root.nix ];

  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.firefox = {
      enable = lib.mkEnableOption "Enable Firefox (Wayland-only)";
      pipewireOverride = lib.mkOption {
        description = "Override Pipewire support in Firefox. null = auto-detect from system config";
        type = lib.types.nullOr lib.types.bool;
        default = null;
      };
    };

    config = lib.mkIf config.firefox.enable (
      let
        usePipewire =
          if config.firefox.pipewireOverride != null
          then config.firefox.pipewireOverride
          else pipewireEnabled;
      in
      {
        homeManagerUser = {
          home.sessionVariables = {
            BROWSER = "firefox";
          };

          xdg.portal = {
            enable = true;
            extraPortals = [ pkgs.xdg-desktop-portal-wlr ];
            config.common.default = "*";
          };

          # You might need to uncomment this if your profile's updated.
          # home.file.".mozilla/firefox/profiles.ini".force = true;

          programs.firefox = {
            enable = true;
            # Keep the pre-26.05 home-manager default explicitly. The XDG path
            # (${config.xdg.configHome}/mozilla/firefox) needs a manual move of
            # ~/.mozilla/firefox on every machine.
            configPath = lib.mkDefault ".mozilla/firefox";
            # pkgs.firefox already has PipeWire. Turning it off only drops
            # libpipewire from the wrapper's library path; the cached
            # firefox-unwrapped is reused either way.
            package =
              if usePipewire
              then pkgs.firefox
              else pkgs.wrapFirefox (pkgs.firefox-unwrapped.override { withPipewire = false; }) { };

            policies = {
              AppAutoUpdate = false;
              BackgroundAppUpdate = false;

              DisableTelemetry = true;
              DisableFirefoxStudies = true;
              EnableTrackingProtection = {
                Value = true;
                Locked = true;
                Cryptomining = true;
                Fingerprinting = true;
              };

              DontCheckDefaultBrowser = true;
              DisablePocket = true;
              SearchBar = "unified";
            };

            profiles.default = {
              id = 0;
              isDefault = true;
              settings = {
                # Disable AI features
                "browser.ml.chat.enabled" = false;
                "browser.ml.chat.page" = false;
                "browser.ml.linkPreview.enabled" = false;
                "browser.tabs.groups.smart.enabled" = false;
                "browser.tabs.groups.smart.userEnabled" = false;
                "browser.translations.enable" = false;
                "browser.ai.control.default" = "blocked";
                "browser.ai.control.linkPreviewKeyPoints" = "blocked";
                "browser.ai.control.pdfjsAltText" = "blocked";
                "browser.ai.control.sidebarChatbot" = "blocked";
                "browser.ai.control.smartTabGroups" = "blocked";
                "browser.ai.control.translations" = "blocked";
                "extensions.ml.enabled" = false;
                "pdfjs.enableAltText" = false;
              };
              search = {
                force = true;
                default = "google";
                order = [
                  "google"
                  "ddg"
                  "wikipedia"
                ];
                privateDefault = "ddg";
                engines =
                  let
                    nixIcon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                  in
                  {
                    "Nix Packages" = {
                      definedAliases = [ "@nixpkgs" "@np" ];
                      icon = nixIcon;
                      urls = [
                        {
                          template = "https://search.nixos.org/packages";
                          params = [
                            { name = "channel"; value = "unstable"; }
                            { name = "query"; value = "{searchTerms}"; }
                          ];
                        }
                      ];
                    };
                    "Nix Options" = {
                      definedAliases = [ "@nix" "@no" ];
                      icon = nixIcon;
                      urls = [
                        {
                          template = "https://search.nixos.org/options";
                          params = [
                            { name = "channel"; value = "unstable"; }
                            { name = "query"; value = "{searchTerms}"; }
                          ];
                        }
                      ];
                    };
                    "NixOS Wiki" = {
                      definedAliases = [ "@nixwiki" "@nixoswiki" ];
                      icon = nixIcon;
                      urls = [
                        {
                          template = "https://wiki.nixos.org/w/index.php";
                          params = [
                            { name = "search"; value = "{searchTerms}"; }
                          ];
                        }
                      ];
                    };
                    "Home-Manager Options" = {
                      definedAliases = [ "@nixhm" "@home-manager" "@hm" ];
                      icon = nixIcon;
                      urls = [
                        {
                          template = "https://home-manager-options.extranix.com/";
                          params = [
                            { name = "channel"; value = "unstable"; }
                            { name = "query"; value = "{searchTerms}"; }
                          ];
                        }
                      ];
                    };
                  };
              };
            };
          };
        };
      }
    );
  });

  config = lib.mkIf (homev4.anyEnabled config "firefox") {
    environment.pathsToLink = [
      "/share/applications"
      "/share/xdg-desktop-portal"
    ];
  };
}
