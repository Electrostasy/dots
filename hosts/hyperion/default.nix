{ pkgs, modulesPath, ... }:

let
  pkgs' = import pkgs.path {
    crossSystem = "aarch64-linux";
    localSystem = "x86_64-linux";
  };
in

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
    ../../profiles/image/generic-efi.nix
  ];

  hardware.deviceTree = {
    name = "rockchip/rk3576-armsom-sige5.dtb";

    overlays = [
      {
        name = "red-led-on-panic-overlay";
        dtsFile = ./red-led-on-panic.dtso;
      }
      {
        name = "fan-control-overlay";
        dtsFile = ./fan-control.dtso;
      }
    ];
  };

  boot = {
    loader.systemd-boot.enable = true;

    kernelPackages = pkgs.linuxPackagesFor pkgs'.linuxKernel.kernels.linux_7_3;
    kernelPatches = map (p: { name = if p ? name then p.name else baseNameOf p; patch = p; }) [
      # [PATCH v11 0/6] Add support for Rockchip PWMv4
      # https://lore.kernel.org/linux-rockchip/20261223035832.3903082-1-damon.ding@rock-chips.com/
      (pkgs.fetchurl {
        name = "0001-v11-1-6-dt-bindings-pwm-Add-Rockchip-RK3576-PWMv4-controller.diff";
        url = "https://lore.kernel.org/linux-rockchip/20261223035832.3903082-2-damon.ding@rock-chips.com/raw";
        hash = "sha256-gxzqsEUCD7gW81izlr7IcUNdAW527nMMAYYGs0vPBdA=";
      })
      (pkgs.fetchurl {
        name = "0002-v11-2-6-mfd-rockchip-pwm-v4-Add-Rockchip-PWMv4-core-driver.diff";
        url = "https://lore.kernel.org/linux-rockchip/20261223035832.3903082-3-damon.ding@rock-chips.com/raw";
        hash = "sha256-AFlyUBVP+LKeAX1XLm3FhI2afTTfIb4G7eR2626iKmk=";
      })
      (pkgs.fetchurl {
        name = "0003-v11-3-6-pwm-rockchip-Add-support-for-PWMv4.diff";
        url = "https://lore.kernel.org/linux-rockchip/20261223035832.3903082-4-damon.ding@rock-chips.com/raw";
        hash = "sha256-OquAeJiRN1qNLGSiGqFJ+qf86r/zpQSRmJ+rewFQVZg=";
      })
      (pkgs.fetchurl {
        name = "0004-v11-4-6-counter-chrdev-Fix-device-reference-leak-in-counter_chrdev_release.diff";
        url = "https://lore.kernel.org/linux-rockchip/20261223035832.3903082-5-damon.ding@rock-chips.com/raw";
        hash = "sha256-a6VyeAXsA+7FV898MpLSC03z47vvRvIjlYB+KxtgMnw=";
      })
      (pkgs.fetchurl {
        name = "0005-v11-5-6-counter-Add-rockchip-pwm-capture-driver.diff";
        url = "https://lore.kernel.org/linux-rockchip/20261223035832.3903082-6-damon.ding@rock-chips.com/raw";
        hash = "sha256-LHd7TQbS1QUWD4sIhuD6dFWqVDvLAUMPFT6Yh6XOZVk=";
      })
      (pkgs.fetchurl {
        name = "0006-v11-6-6-arm64-dts-rockchip-add-PWM-nodes-to-RK3576-SoC-dtsi.diff";
        url = "https://lore.kernel.org/linux-rockchip/20261223035832.3903082-7-damon.ding@rock-chips.com/raw";
        hash = "sha256-t0ZZJXgeosWHJOQpLi2AT5e/hQ79kFah+GpUoaBwmAE=";
      })
    ];

    initrd.supportedFilesystems.ext4 = true;
  };

  networking.hostName = "hyperion";

  services.journald = {
    upload = {
      enable = true;

      settings.Upload.URL = "http://phobos.sol.tailnet.0x6776.lt";
    };

    settings.Journal.Storage = "volatile";
  };

  system.stateVersion = "25.05";
}
