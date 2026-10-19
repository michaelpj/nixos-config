# Filesystem layout. nixos-facter (see configuration.nix) detects the rest
# of the hardware but deliberately does not manage fileSystems or
# swapDevices, so those live here by hand.
{ ... }:

{
  fileSystems."/" =
    {
      device = "zroot/local/root";
      fsType = "zfs";
      neededForBoot = true;
    };

  fileSystems."/boot" =
    {
      device = "/dev/disk/by-uuid/3A86-3082";
      fsType = "vfat";
      neededForBoot = true;
    };

  fileSystems."/home/michael" =
    {
      device = "zroot/persist/user/michael";
      fsType = "zfs";
    };

  fileSystems."/nix" =
    {
      device = "zroot/local/nix";
      fsType = "zfs";
      neededForBoot = true;
    };

  fileSystems."/persist" =
    {
      device = "zroot/persist/system";
      fsType = "zfs";
      neededForBoot = true;
    };

  fileSystems."/var/lib" =
    {
      device = "zroot/persist/lib";
      fsType = "zfs";
    };

  fileSystems."/var/log/journal" =
    {
      device = "zroot/persist/journal";
      fsType = "zfs";
      neededForBoot = true;
    };

  swapDevices = [
    { device = "/dev/disk/by-label/swap"; }
  ];
}
