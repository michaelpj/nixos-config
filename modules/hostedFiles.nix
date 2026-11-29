{ domain, enableSsl }:
{ config, pkgs, cv, ... }:
let
  www = "www.${domain}";
  # this should join all the files together in future when there are more
  files = cv;
in
{
  services.nginx.virtualHosts."${www}" = {
    locations."/files/".alias = files + "/";
  };
}
