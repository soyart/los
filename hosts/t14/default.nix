{ lib, pkgs, hostname, inputs, ... }:

let
  username = "artnoi";

in
{
  imports = [
    ./no_tpm.nix
    ./hardware.nix
    ./impermanence.nix
    ./configuration.nix

    ../../modules/system/syspkgs.nix
    ../../modules/system/users.nix
    ../../modules/system/ramdisk.nix
    ../../modules/system/zfs.nix

    ../../defaults/system/nix
    ../../defaults/system/net/laptop.nix

    # homev2 module system (attrsOf-based per-user config)
    ../../modules/homev2
  ];

  # Per-user configuration using homev2
  los.homev2 = {
    "${username}" = import ../../presets/homev2/sway-dev.nix
      {
        inherit lib pkgs inputs;
        withRust = true;
        withGo = true;
      } // {
      zsh.enable = true;
    };
  };

  networking.hostName = hostname;
  users.mutableUsers = false;

  boot = {
    kernelPackages = pkgs.linuxPackages_latest;
    blacklistedKernelModules = [
      "uvcvideo"

      "tpm"
      "tpm_crb"
      "tpm_tis"

      "btusb"
      "btrtl"
      "bluetooth"

      "firewire-core"
      "firewire-sbp2"
      "thunderbolt"
      "joydev"
      "floppy"
      "parport"
      "parport-pc"
    ];

    # Use the systemd-boot EFI boot loader.
    loader = {
      grub.enable = false;
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };

    initrd.luks.devices = {
      crypted = {
        device = "/dev/disk/by-uuid/31e319df-c4fe-48f5-82f5-49c7a5503119";
        allowDiscards = true;
      };
    };
  };

  los = {
    users = [
      {
        username = username;
        superuser = true;
        hashedPassword = "$y$j9T$QZuckOzqsP51oy3Zcy80a0$pKmSSkRU4.0DIbhsGv1ZwQ277iqdkBOHRSQ8WkCMcG1";
        homeStateVersion = "24.05";
      }
      {
        username = "los-t14-normal-user";
        superuser = false;
        hashedPassword = "$6$3/KBWh.tWFriD8Pr$WCQHYNEbz2BnOF0ZLmXclgEGHSiSTi0S87nImMk2dH.lKGk.wfgJkjPsKbu7vLXsiZRugfwW5EBHSDTfy04rt1";
        homeStateVersion = "24.05";
      }
    ];

    ramDisks = {
      "/tmp" = {
        group = "wheel";
      };
      "/rd" = {
        size = "2G";
        group = username;
        owner = username;
      };
    };

    zfs = {
      enable = true;
      enableTrim = true;
      hostId = "f22a16bd";
    };

    syspkgs = [
      ../../packages/base
      ../../packages/devel
      ../../packages/net
      ../../packages/laptop
      ../../packages/nix-extras
    ];
  };

  environment.systemPackages = [
    # Other packages go here
  ];

  # journald drop-in instead of services.journald.{extraConfig,settings}:
  # extraConfig was removed from nixpkgs and settings doesn't exist in older
  # locks, while systemd reads journald.conf.d on any version.
  environment.etc."systemd/journald.conf.d/50-los.conf".text = ''
    [Journal]
    SystemMaxUse=100M
  '';

  programs.nano.enable = false;

  services = {
    fwupd.enable = true;
    locate.enable = true;
    # automatic-timezoned requires avahi as well
    # See issues:
    # automatic-timezoned and geoclue2 https://github.com/NixOS/nixpkgs/issues/329522
    # geoclue2 failures due to Mozilla Location Service going defunct https://github.com/NixOS/nixpkgs/issues/321121
    automatic-timezoned.enable = true;
    avahi.enable = true;
  };
}
