{ config, pkgs, ... }:

{
  preservation.preserveAt."/persist/state".directories = [
    { directory = config.services.postgresql.dataDir; user = config.users.users.postgres.name; }
    { directory = config.services.prosody.dataDir; user = config.services.prosody.user; }
  ];

  security.acme.certs."0x6776.lt" = {
    extraDomainNames = [
      "xmpp.0x6776.lt"
      "muc.0x6776.lt"
      "files.0x6776.lt"
    ];

    postRun = ''
      systemctl --no-block restart prosody
    '';
  };

  services.postgresql = {
    enable = true;

    ensureDatabases = [ "prosody" ];
    ensureUsers = [
      {
        name = "prosody";
        ensureDBOwnership = true;
        ensureClauses = {
          login = true;
        };
      }
    ];
  };

  services.prosody = {
    enable = true;

    package = pkgs.prosody.override {
      withExtraLuaPackages = ps: with ps; [ luadbi-postgresql ];
    };

    admins = [ "electro@0x6776.lt" ];

    s2sSecureAuth = true;

    ssl = {
      cert = "/run/credentials/prosody.service/fullchain.pem";
      key = "/run/credentials/prosody.service/key.pem";
    };

    virtualHosts."xmpp.0x6776.lt" = {
      enabled = true;

      domain = "0x6776.lt";
    };

    httpPorts = [ 5280 ];
    httpsPorts = [ 5281 ];

    extraConfig = ''
      c2s_ports = { 5222 }
      s2s_ports = { 5269 }
      c2s_direct_tls_ports = { 5223 }
      s2s_direct_tls_ports = { 5270 }

      storage = "sql"
      sql = {
        driver = "PostgreSQL",
        database = "prosody",
        username = "prosody",
        password = "",
        host = "/run/postgresql",
      }

      archive_expires_after = "never"
    '';

    muc = [
      {
        domain = "muc.0x6776.lt";
        restrictRoomCreation = true;
        maxHistoryMessages = 100;
      }
    ];

    httpFileShare = {
      domain = "files.0x6776.lt";
      http_external_url = "https://files.0x6776.lt/xmpp/";
      http_file_share_size_limit = 20 * 1024 * 1024; # 20 MiB.
    };
  };

  services.nginx.virtualHosts = {
    "0x6776.lt".locations."= /.well-known/host-meta" = {
      alias = pkgs.writeText "host-meta.xml" ''
        <?xml version="1.0" encoding="UTF-8"?>
        <XRD xmlns="http://docs.oasis-open.org/ns/xri/xrd.xsd">
        </XRD>
      '';

      extraConfig = ''
        default_type application/xrd+xml;
        add_header Cache-Control "public, max-age=86400";
      '';
    };

    "files.0x6776.lt" = {
      forceSSL = true;
      useACMEHost = "0x6776.lt";

      locations."/xmpp" = {
        proxyPass = "http://127.0.0.1:5280/";
        recommendedProxySettings = true;
        extraConfig = ''
          proxy_buffering off;
          tcp_nodelay on;
        '';
      };
    };
  };

  systemd.services.prosody = {
    after = [
      "nginx.service"
      "postgresql.service"
      "acme-0x6776.lt.service"
    ];

    wants = [
      "nginx.service"
      "postgresql.service"
      "acme-0x6776.lt.service"
    ];

    serviceConfig.LoadCredential = [
      "fullchain.pem:${config.security.acme.certs."0x6776.lt".directory}/fullchain.pem"
      "key.pem:${config.security.acme.certs."0x6776.lt".directory}/key.pem"
    ];
  };

  networking.firewall.allowedTCPPorts = [
    5222 # mod_c2s: client-to-server connections.
    5223 # mod_c2s: client-to-server connections over TLS.
    5269 # mod_s2s: server-to-server connections.
    5270 # mod_s2s: server-to-server connections over TLS.
  ];
}
