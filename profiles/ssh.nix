{ config, lib, ... }:

{
  preservation.preserveAt."/persist/state".files = [
    { file = "/etc/ssh/ssh_host_ed25519_key"; mode = "0600"; configureParent = true; parent.mode = "0755"; }
    { file = "/etc/ssh/ssh_host_ed25519_key.pub"; mode = "0644"; }
    { file = "/etc/ssh/ssh_host_mldsa44_ed25519_key"; mode = "0600"; }
    { file = "/etc/ssh/ssh_host_mldsa44_ed25519_key.pub"; mode = "0644"; }
  ];

  services.openssh = {
    enable = true;

    ports = [ 3101 ];
    startWhenNeeded = true;
    authorizedKeysInHomedir = false;

    # sshd-keygen.service fails to generate the host keys when they are managed
    # with the preservation module - neither bind mounts nor symlinks work.
    hostKeys = [
      {
        type = "ed25519";
        path = (lib.optionalString config.preservation.enable "/persist/state") + "/etc/ssh/ssh_host_ed25519_key";
      }
      {
        type = "mldsa44-ed25519";
        path = (lib.optionalString config.preservation.enable "/persist/state") + "/etc/ssh/ssh_host_mldsa44_ed25519_key";
      }
    ];

    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  systemd.services.sshd-keygen = {
    requires = [ "preservation.target" ];
    after = [ "preservation.target" ];
  };
}
