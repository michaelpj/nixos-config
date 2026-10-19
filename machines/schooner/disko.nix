# Declarative disk layout, describing the disk as it is currently partitioned.
# disko generates the fileSystems and swapDevices entries from this.
#
# This machine was NOT installed with disko. The layout below was written to
# match the existing disk, so never run the generated disko script on it
# (`disko --mode destroy,format,mount ...` would wipe everything). It is here
# so that a reinstall, or a new machine, can reproduce the layout.
#
# Partition sizes are rounded; the existing swap partition is ~68.2G.
# The pool's ashift was left at the default when it was created.
{ ... }:

let
  legacy = { options.mountpoint = "legacy"; };
in
{
  disko.devices = {
    disk.main = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-WD_BLACK_SN850X_2000GB_231915802721";
      content = {
        type = "gpt";
        partitions = {
          boot = {
            # Explicit labels so the by-partlabel paths disko generates match
            # the labels already on the disk (disko would otherwise default to
            # e.g. "disk-main-boot").
            label = "boot";
            type = "EF00";
            size = "512M";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
            };
          };
          root = {
            label = "root";
            # Everything except the swap partition at the end of the disk.
            end = "-68G";
            content = {
              type = "zfs";
              pool = "zroot";
            };
          };
          swap = {
            label = "swap";
            size = "100%";
            content.type = "swap";
          };
        };
      };
    };

    zpool.zroot = {
      type = "zpool";
      rootFsOptions = {
        mountpoint = "none";
        compression = "zstd";
        checksum = "edonr";
        xattr = "sa";
        acltype = "posix";
        dnodesize = "auto";
        relatime = "on";
      };
      datasets = {
        # Ephemeral state
        "local" = { type = "zfs_fs"; options.mountpoint = "none"; };
        "local/root" = legacy // { type = "zfs_fs"; mountpoint = "/"; };
        "local/nix" = legacy // { type = "zfs_fs"; mountpoint = "/nix"; };

        # State that must survive
        "persist" = {
          type = "zfs_fs";
          options = {
            mountpoint = "none";
            "com.sun:auto-snapshot" = "true";
          };
        };
        "persist/system" = legacy // { type = "zfs_fs"; mountpoint = "/persist"; };
        "persist/lib" = legacy // { type = "zfs_fs"; mountpoint = "/var/lib"; };
        "persist/journal" = legacy // { type = "zfs_fs"; mountpoint = "/var/log/journal"; };
        "persist/user" = { type = "zfs_fs"; options.mountpoint = "none"; };
        "persist/user/michael" = legacy // { type = "zfs_fs"; mountpoint = "/home/michael"; };

        # Slop space so the pool can never be filled completely (ZFS performs
        # badly, and can get stuck, when full). Shrink the reservation to recover.
        "reserved" = {
          type = "zfs_fs";
          options = {
            canmount = "off";
            reservation = "200G";
            quota = "200G";
          };
        };
      };
    };
  };

  # disko has no per-dataset neededForBoot; / and /nix get it automatically.
  fileSystems."/boot".neededForBoot = true;
  fileSystems."/persist".neededForBoot = true;
  fileSystems."/var/log/journal".neededForBoot = true;
}
