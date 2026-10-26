{ config, pkgs, ... }:

{
  networking = {
    networkmanager.enable = true;
    # Leave DNS to NetworkManager/Mullvad. Hardcoding a public resolver here
    # would send queries outside the VPN tunnel and defeat Mullvad's DNS-leak
    # protection.
    firewall.enable = true;
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    settings = {
      server.use-ipv6 = true;
      publish."disable-publishing" = false;
    };
    # mDNS needs UDP 5353 through the firewall.
    openFirewall = true;
  };
  services.mullvad-vpn = {
    enable = true;
  };
}
