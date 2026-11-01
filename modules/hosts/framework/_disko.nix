let
  btrfsOptions = [
    "compress=zstd"
    "noatime"
  ];
in
{
  disko.devices.disk.main = {
    type = "disk";
    # Placeholder: set to the 2280 drive's /dev/disk/by-id path during install (INSTALL.md)
    device = "/dev/disk/by-id/nvme-SHPP41-2000GM_ASCBN54621230BT4L";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        luks = {
          size = "100%";
          content = {
            type = "luks";
            name = "cryptroot";
            settings.allowDiscards = true;
            content = {
              type = "btrfs";
              extraArgs = [ "-f" ];
              subvolumes = {
                "@root" = {
                  mountpoint = "/";
                  mountOptions = btrfsOptions;
                };
                "@nix" = {
                  mountpoint = "/nix";
                  mountOptions = btrfsOptions;
                };
                "@persist" = {
                  mountpoint = "/persist";
                  mountOptions = btrfsOptions;
                };
                "@log" = {
                  mountpoint = "/var/log";
                  mountOptions = btrfsOptions;
                };
                "@swap" = {
                  mountpoint = "/.swapvol";
                  swap.swapfile.size = "64G";
                };
              };
              # Blank snapshot that the rollback restores @root from on every boot
              postCreateHook = ''
                mnt=$(mktemp -d)
                mount /dev/mapper/cryptroot "$mnt" -o subvol=/
                btrfs subvolume snapshot -r "$mnt/@root" "$mnt/@root-clean"
                umount "$mnt"
              '';
            };
          };
        };
      };
    };
  };

  fileSystems."/persist".neededForBoot = true;
  fileSystems."/var/log".neededForBoot = true;
}
