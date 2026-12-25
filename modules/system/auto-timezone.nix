{ lib, config, ... }:

let
  cfg = config.los.auto-timezone;
  withIwd = config.los.net.iwd.enable;

in

{
  options.los.auto-timezone.enable = lib.mkEnableOption "Enable automatic timezone";

  config = lib.mkIf cfg.enable {
    services = {
      automatic-timezoned.enable = true;
      avahi.enable = true;
      # geoclue2.enable = true; # Set by automatic-timezoned
    };

    # With iwd, we need to fallback to [ip] source with method reallyfreegeoip
    # This is because geoclue2 only looks for wpa_supplicant dbus
    environment.etc."geoclue/geoclue.conf".text = lib.mkIf withIwd ''
      # START los.auto-timezone #

      [ip]
      enable=true
      method=ichnaea
      url=https://api.beacondb.net/v1/geolocate

      # END los.auto-timezone #
    '';
  };
}

