{ pkgs, ... }:

{
  imports = [
    ../../profiles/common.nix
    ../../profiles/firefox.nix
    ../../profiles/fonts.nix
    ../../profiles/gnome.nix
    ../../profiles/mpv.nix
    ../../profiles/mullvad.nix
    ../../profiles/neovim
    ../../profiles/networking.nix
    ../../profiles/nfs-share.nix
    ../../profiles/shell.nix
    ../../profiles/ssh.nix
    ../../profiles/tailscale.nix
    ../../profiles/telemetry.nix
    ../../profiles/users/electro.nix
    ./audio.nix
    ./gaming.nix
  ];

  nixpkgs = {
    hostPlatform.system = "x86_64-linux";
    overlays = [
      (import ../../overlays/qemu-unshare-fix)
    ];
  };

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };

    kernelPackages = pkgs.linuxPackages_latest;

    initrd = {
      luks.forceLuksSupportInInitrd = true;
      supportedFilesystems.btrfs = true;

      restoreRoot = {
        enable = true;

        device = "/dev/mapper/root";
      };

      availableKernelModules = [
        "xhci_pci"
        "ahci"
        "nvme"
        "usbhid"
        "sd_mod"
      ];
    };

    binfmt.emulatedSystems = [ "aarch64-linux" ];
  };

  environment.systemPackages = with pkgs; [
    freecad
    gimp
    kicad
    libreoffice
    picard
    (prusa-slicer.overrideAttrs (prevAttrs: {
      patches = prevAttrs.patches or [] ++ [
        (pkgs.fetchpatch {
          name = "0001-fix-clang-warnings.patch";
          url = "https://github.com/NixOS/nixpkgs/raw/6c25eb67978ac4bd8ab065da78d5a58ce6bae0bb/pkgs/by-name/pr/prusa-slicer/fix-clang-warnings.patch";
          hash = "sha256-VUFsA62U/AjKBAIBfnBmo6BP/r8pmilsWBr/JYmQDjQ=";
        })
      ];
    }))
  ];

  hardware = {
    cpu.intel.updateMicrocode = true;
    enableRedistributableFirmware = true;
    keyboard.qmk.enable = true;
  };

  fileSystems = {
    "/nix" = {
      device = "/dev/mapper/root";
      fsType = "btrfs";
      options = [
        "subvol=nix"
        "noatime"
      ];
    };

    "/persist" = {
      device = "/dev/mapper/root";
      fsType = "btrfs";
      options = [
        "subvol=persist"
        "noatime"
      ];
      neededForBoot = true;
    };
  };

  preservation = {
    enable = true;

    preserveAt."/persist/state".users.electro.directories = [
      ".config/FreeCAD"
      ".config/MusicBrainz"
      ".config/PrusaSlicer"
      ".config/kicad"
      ".local/share/FreeCAD"
      ".local/share/kicad"
    ];
  };

  networking.hostName = "terra";

  systemd.tmpfiles.settings."10-snapper"."/persist/state/.snapshots"."v".mode = "0770";
  services.snapper = {
    persistentTimer = true;
    filters = "/nix/store";

    configs.state = {
      SUBVOLUME = "/persist/state";
      TIMELINE_CREATE = true;
      TIMELINE_CLEANUP = true;
      TIMELINE_LIMIT_MONTHLY = 0;
      TIMELINE_LIMIT_QUARTERLY = 0;
      TIMELINE_LIMIT_YEARLY = 0;
    };
  };

  system.stateVersion = "24.11";
}
