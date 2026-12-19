{ config, lib, ... }:

{
  sops.secrets = {
    electroPassword = {
      neededForUsers = true;
    };

    electroIdentity = {
      mode = "0400";
      owner = config.users.users.electro.name;
    };
  };

  preservation.preserveAt."/persist/state".users.electro.files = [
    { file = ".ssh/known_hosts"; mode = "0644"; parent.mode = "0700"; }
  ];

  systemd = {
    tmpfiles.settings.ssh."/home/electro/.ssh/id_ed25519"."L".argument = "/run/secrets/electroIdentity";
    targets.preservation = {
      wants = [ "sops-install-secrets.service" ];
      after = [ "sops-install-secrets.service" ];
    };
  };

  users.users.electro = {
    isNormalUser = true;
    uid = 1000;
    hashedPasswordFile = config.sops.secrets.electroPassword.path;
    extraGroups = [ "wheel" ] ++ lib.optional config.networking.networkmanager.enable "networkmanager";

    openssh.authorizedKeys.keyFiles = [
      ../../hosts/mercury/id_mldsa44_ed25519_electro.pub
      ../../hosts/terra/id_mldsa44_ed25519_electro.pub
      ../../hosts/venus/id_mldsa44_ed25519_electro.pub
    ];
  };

  environment.systemPackages = [
    config.programs.ssh.package
  ];
}
