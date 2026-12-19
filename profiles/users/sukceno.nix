{ config, ... }:

{
  sops.secrets.sukcenoPassword = {
    neededForUsers = true;
  };

  users.users.sukceno = {
    isNormalUser = true;
    uid = 1001;

    hashedPasswordFile = config.sops.secrets.sukcenoPassword.path;
  };
}
