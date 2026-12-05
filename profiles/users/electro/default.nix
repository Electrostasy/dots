{ config, lib, ... }:

{
  sops.secrets = {
    # The user has the same hashed password across all hosts.
    electroPassword = {
      sopsFile = ./secrets.yaml;
      neededForUsers = true;
    };

    # The user's ssh private key has to be unique to every host, configured in
    # the per-host sops.defaultSopsFile option.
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
      ../../../hosts/mercury/id_ed25519_electro.pub
      ../../../hosts/terra/id_ed25519_electro.pub
      ../../../hosts/venus/id_ed25519_electro.pub
    ];
  };

  environment.systemPackages = [
    config.programs.ssh.package
  ];
}
