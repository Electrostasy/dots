{ pkgs, modulesPath, ... }:

{
  imports = [
    "${modulesPath}/profiles/minimal.nix"
    ../../profiles/common.nix
    ../../profiles/hardened.nix
    ../../profiles/networking.nix
    ../../profiles/shell.nix
    ../../profiles/ssh.nix
    ../../profiles/tailscale.nix
    ../../profiles/telemetry.nix
    ../../profiles/users/electro.nix
    ../../profiles/zramswap.nix
  ];

  nixpkgs.hostPlatform.system = "aarch64-linux";

  image.modules.default.imports = [
    ../../profiles/image/expand-root.nix
    ../../profiles/image/generic-extlinux.nix
  ];

  hardware.deviceTree = {
    name = "rockchip/rk3588-nanopc-t6-lts.dtb";

    overlays = [
      {
        name = "led-indicators-overlay";
        dtsFile = ./led-indicators.dtso;
      }
      {
        name = "fan-control-overlay";
        dtsFile = ./fan-control.dtso;
      }
    ];
  };

  boot = {
    loader.generic-extlinux-compatible.enable = true;

    kernelPackages = pkgs.linuxPackages_latest;
  };

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "ext4";
    };

    "/boot" = {
      device = "/dev/disk/by-label/BOOT";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
  };

  networking.hostName = "mars";

  services.journald = {
    upload = {
      enable = true;

      settings.Upload.URL = "http://phobos.sol.tailnet.0x6776.lt";
    };

    settings.Journal.Storage = "volatile";
  };

  system.stateVersion = "24.11";
}
