{ config, lib, ... }:

{
  sops.secrets.tailscaleKey.sopsFile = ../secrets/profiles/tailscale.yaml;

  preservation.preserveAt."/persist/state".directories = [ "/var/lib/tailscale" ];

  environment.shellAliases.ts = "tailscale";

  services.tailscale = {
    enable = true;

    # Generate new keys on the host running headscale using:
    # $ headscale --user sol preauthkeys create --expiration 99y
    authKeyFile = config.sops.secrets.tailscaleKey.path;

    extraUpFlags = [
      "--login-server" "https://controlplane.0x6776.lt"

      # If `extraUpFlags` is changed, then we will require manual intervention with
      # `tailscale up` after activation, repeating all the `extraUpFlags`, and
      # adding `--reset` to the end anyway.
      "--reset"
    ];
  };

  # For some reason, tailscale does not always successfully add the tailnet to
  # /etc/resolv.conf, so hardcode it here.
  networking.search = [ "sol.tailnet.0x6776.lt" ];

  networking.networkmanager.unmanaged = [ config.services.tailscale.interfaceName ];
  systemd.network.wait-online.ignoredInterfaces = [ config.services.tailscale.interfaceName ];

  programs.ssh.extraConfig = ''
    Match exec "timeout 0.05s tailscale ip %h &> /dev/null"
      Port 3101
  '';

  # Address a race condition when Tailscale tries to connect to the
  # controlplane while Mullvad is initializing, leaving Tailscale unconnected.
  systemd.services.tailscaled.before = lib.mkIf config.services.mullvad-vpn.enable [ "mullvad-daemon.service" ];
}
