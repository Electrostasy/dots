{ config, pkgs, lib, ... }:

{
  system = {
    etc.overlay.enable = true;
    nixos-init.enable = true;
    tools.nixos-rebuild.enableRun0Elevation = true;
  };

  sops = {
    defaultSopsFile = ../secrets/hosts/${config.networking.hostName}.yaml;
    age.keyFile = "/var/lib/sops-nix/keys.txt";

    # Do not scan for ssh/gpg keys.
    age.sshKeyPaths = [];
    gnupg.sshKeyPaths = [];
  };

  nix = {
    package = pkgs.lixPackageSets.stable.lix;

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 15d";
    };

    settings = {
      # Do not download a global flake registry, we use the system registry set
      # up by NixOS where `nixpkgs` is pinned.
      flake-registry = pkgs.writers.writeJSON "global-registry.json" {
        version = 2;
        flakes = [ ];
      };

      experimental-features = [
        "flakes"
        "nix-command"
      ];

      # When deploying NixOS configurations with `nixos-rebuild --target-host`,
      # we can get an error about missing valid signatures for store paths
      # built on the build host:
      # https://github.com/NixOS/nix/issues/2127#issuecomment-1465191608
      trusted-users = [ "@wheel" ];

      auto-optimise-store = true;
      builders-use-substitutes = true;
      use-xdg-base-directories = true;
    };
  };

  nixpkgs = {
    config.allowAliases = false;
    overlays = [
      (import ../overlays/packages.nix)
    ];
  };
  
  # Only include devicetree dtbs matching the devicetree dtb that is loaded.
  hardware.deviceTree.filter =
    lib.mkIf
      (config.hardware.deviceTree.enable -> config.hardware.deviceTree.name != null)
      (lib.mkDefault (baseNameOf config.hardware.deviceTree.name));

  boot = {
    tmp.useTmpfs = true;

    loader.grub.enable = lib.mkDefault false;

    initrd.systemd = {
      root =
        lib.mkIf
          (!builtins.any (fs: fs.mountPoint == "/") config.system.build.fileSystems)
          "gpt-auto";

      units."sysroot.mount" = lib.mkIf (config.boot.initrd.systemd.root == "gpt-auto") {
        overrideStrategy = "asDropin";
        text = ''
          [Mount]
          Options=noatime
        '';
      };
    };

    zswap = {
      enable = !config.zramSwap.enable;

      # A swap partition discovered by GPT partition auto discovery or a
      # swapfile is always present, otherwise, zram is used instead.
      dynamicSwap = true;
    };
  };

  time.timeZone = "Europe/Vilnius";

  i18n = {
    defaultLocale = "lt_LT.UTF-8";

    extraLocaleSettings = {
      LC_MESSAGES = "en_US.UTF-8";
      LC_TIME = "en_DK.UTF-8";
    };
  };

  environment = {
    # We do not need an explanation why we cannot run dynamically linked,
    # unpatched binaries on NixOS.
    stub-ld.enable = lib.mkDefault false;

    # Tell `sops` where to find the private key.
    sessionVariables.SOPS_AGE_KEY_FILE = config.sops.age.keyFile;

    defaultPackages = lib.mkDefault [ ];
    corePackages = lib.mkForce [ ];
  };

  preservation.preserveAt = {
    "/persist/cache" = {
      commonMountOptions = [ "x-gvfs-hide" ];

      users = {
        root = {
          home = "/root";
          directories = [ ".cache/nix" ];
        };

        electro = {
          directories = [ ".cache/nix" ];
        };
      };
    };

    "/persist/state" = {
      commonMountOptions = [ "x-gvfs-hide" ];

      directories = [
        "/etc/nixos"
        "/var/lib/systemd"
        "/var/log/journal"

        {
          directory = dirOf config.sops.age.keyFile;
          mode = "1700";
          user = "root";
          group = "root";
          inInitrd = true;
        }
      ];

      files = [
        "/etc/group"
        "/etc/passwd"
        "/etc/subgid"
        "/etc/subuid"

        # If /etc/machine-id is a mountpoint, systemd-machine-id-commit fails
        # because it is not on a temporary file system - it must be a symlink.
        { file = "/etc/machine-id"; inInitrd = true; how = "symlink"; }
      ];
    };
  };

  # Ensures that systemd commits the generated machine id to persistent storage
  # on first boot, when /etc/machine-id is uninitialized.
  boot.initrd.systemd.tmpfiles.settings.preservation = lib.mkIf config.preservation.enable {
    "/sysroot/persist/state/etc/machine-id".f.argument = "uninitialized";
  };

  systemd.tmpfiles.settings.sops = {
    # Ensure the age key file directory exists and has restrictive permissions.
    ${dirOf config.sops.age.keyFile}.d = {
      mode = "1700";
      user = "root";
      group = "root";
    };

    # Ensure the age key file has restrictive permissions.
    ${config.sops.age.keyFile}.z = {
      mode = "0600";
      user = "root";
      group = "root";
    };
  };

  # Fontconfig is enabled by default even on headless systems.
  fonts.fontconfig.enable = lib.mkDefault config.services.graphical-desktop.enable;

  security = {
    sudo.enable = false;
    polkit.enablePkexecWrapper = false;
    run0 = {
      enable = true;
      persistentAuth = {
        enable = true;
        enableRemote = true;
      };
    };

    account-utils.enable = true;
  };

  services.userborn.enable = true;
  users.mutableUsers = lib.mkDefault false;
}
