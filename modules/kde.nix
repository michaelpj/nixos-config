{ config, pkgs, ... }:
{
  services.desktopManager.plasma6.enable = true;

  # Plasma Login Manager (SDDM fork, Plasma 6.6+). Always kwin/Wayland, fixed
  # Breeze theme, configured via the "Login Screen" KCM it ships.
  services.displayManager.plasma-login-manager.enable = true;

  programs.kdeconnect.enable = true;
}
