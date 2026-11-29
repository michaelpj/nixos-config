{ domain, enableSsl, ... }:
{ config, pkgs, lib, ... }:
let
  www = "www.${domain}";
  enableACME = enableSsl;
  forceSSL = enableSsl;
  extraConfig = lib.optionalString enableSsl ''
    add_header Strict-Transport-Security "max-age=31536000" always;
  '';
in
{
  # lets the webserver start so it can serve challenges
  security.acme = {
    acceptTerms = true;
    defaults.email = "me@michaelpj.com";
  };

  services.nginx = {
    enable = true;

    # Redirect bare domain to www
    # Note: doesn't do anything when deployed to testing
    virtualHosts."${domain}" = {
      inherit enableACME forceSSL extraConfig;

      locations."= /.well-known/keybase.txt".alias = "${../well-known/keybase.txt}";
      locations."/" = {
        extraConfig = "return 301 $scheme://${www}$request_uri;";
      };
    };

    virtualHosts."${www}" = {
      # This makes things work nicely when we're not deployed to the real host, so
      # hostnames don't match
      default = true;
      inherit enableACME forceSSL extraConfig;

      locations."= /blog".return = "301 /blog/";
      locations."/blog/".alias = (pkgs.callPackage ../blog/default.nix { }).blog + "/";
      locations."/".root = ../landing;
    };

    # not entirely sure why I need this, but nginx complains when deployed to virtd without it
    appendHttpConfig = "server_names_hash_bucket_size 64;";
  };

  networking.firewall.allowedTCPPorts = [ 80 ] ++ (if enableSsl then [ 443 ] else [ ]);
}
