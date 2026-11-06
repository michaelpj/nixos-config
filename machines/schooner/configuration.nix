{ config, pkgs, nixos-hardware, disko, lib, ... }:

{
  imports =
    [
      disko.nixosModules.disko
      ./disko.nix
      nixos-hardware.nixosModules.framework-13-7040-amd
    ];

  hardware = {
    # Hardware detection from a nixos-facter report (replaces the
    # nixos-generate-config bits of hardware-configuration.nix). Regenerate with:
    #   sudo nixos-facter -o machines/schooner/facter.json
    facter.reportPath = ./facter.json;
    # NetworkManager manages all interfaces; the facter DHCP module would
    # otherwise add per-interface useDHCP entries that start dhcpcd alongside it.
    facter.detected.dhcp.enable = false;

    trackpoint.emulateWheel = true;
    # Stabilise HFP (hands-free) profile — the MediaTek MT7921 adapter
    # drops the HFP transport every few minutes under default settings.
    bluetooth = {
      enable = true;
      settings = {
        General = {
          FastConnectable = true;                  # stay connectable so reconnects are fast
          ReconnectAttempts = 7;                    # retry on disconnect (default 0)
          ReconnectIntervals = "1,2,4,8,16,32,64"; # exponential backoff (seconds)
          Experimental = true;                     # better codec negotiation + battery reporting
        };
        Policy = {
          AutoEnable = true;                       # auto-enable adapter on boot
        };
      };
    };
    graphics.enable32Bit = true;
    enableRedistributableFirmware = true;
    # this is on by default but let's make sure so we can set it
    wirelessRegulatoryDatabase = true;
  };

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;

    kernelParams = [
      # I don't really care about these issues on my laptop
      "mitigations=off"
      "amdgpu.sg_display=0"
      # Flicker-free boot: silence the console so it doesn't stomp the
      # Plymouth splash. See consoleLogLevel/initrd.verbose below.
      "quiet"
      "udev.log_level=3"
      # Cap the ZFS ARC at 8 GiB. By default it may grow to most of RAM, and
      # it is slow to give memory back under pressure, so it competes with
      # applications and pushes the machine into swap.
      "zfs.zfs_arc_max=${toString (8 * 1024 * 1024 * 1024)}"
    ];

    # Quiet boot for a clean Plymouth splash. Hit Esc during boot to drop
    # the splash and see console output if something hangs.
    consoleLogLevel = 0;

    # Load the GPU driver in the initrd so KMS sets the display mode once,
    # early, and never switches — this is what makes the splash flicker-free
    # rather than flashing when amdgpu takes over from the firmware framebuffer.
    initrd.kernelModules = [ "amdgpu" ];
    # https://community.frame.work/t/framework-nixos-linux-users-self-help/31426/77
    extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom="GB"
      # Prevent btusb from enabling USB autosuspend (causes HFP transport drops on MT7921)
      options btusb enable_autosuspend=0
    '';
  };

  # Prevent USB autosuspend on MediaTek Bluetooth adapter (MT7921)
  # to avoid HFP transport drops — set both control and autosuspend delay
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="e616", ATTR{power/control}="on", ATTR{power/autosuspend}="-1", ATTR{power/autosuspend_delay_ms}="-1"
  '';

  services = {
    fprintd = {
      enable = true;
    };
    fstrim.enable = true;
    fwupd.enable = true;
  };

  # zfs
  boot.supportedFilesystems = [ "zfs" ];
  services.zfs.autoScrub.enable = true;

  virtualisation.docker.enable = true;

  # Local build cache shared by Bazel and Buck2, over the gRPC remote cache API.
  systemd.services.bazel-remote = {
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = ''
        ${lib.getExe pkgs.bazel-remote} \
          --dir /var/cache/bazel-remote \
          --max_size 50 \
          --http_address localhost:9091 \
          --grpc_address localhost:9092
      '';
      DynamicUser = true;
      CacheDirectory = "bazel-remote";
      Restart = "on-failure";
    };
  };

  home-manager.users.michael = {
    home.file.".bazelrc".text = ''
      build --remote_cache=grpc://localhost:9092
    '';
    # Buck2 ignores symlinks inside ~/.buckconfig.d, so link the whole
    # directory rather than the file.
    home.file.".buckconfig.d".source = pkgs.writeTextDir "bazel-remote" ''
      [buck2_re_client]
      engine_address = grpc://localhost:9092
      action_cache_address = grpc://localhost:9092
      cas_address = grpc://localhost:9092
      tls = false
    '';
  };

  # Kill the biggest process before the machine thrashes itself into a
  # lockup. earlyoom only acts when BOTH the memory and swap thresholds are
  # crossed, and this machine has 68G of swap against 60G of RAM, so with
  # the default 10% swap threshold it wouldn't fire until ~61G had been
  # swapped out -- long after the desktop has become unusable. Treat any
  # significant swap use as the signal instead.
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 10;
    freeSwapThreshold = 90;
    enableNotifications = true;
  };

  networking = {
    hostName = "schooner";
    hostId = "0aaddb32";
  };

  system.stateVersion = "23.05";

}
