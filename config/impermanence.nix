{ config, lib, ... }:

{

  environment.persistence."/persist" = {
    directories = [
      "/etc/nixos"
      "/var/lib/libvirt"
      "/var/lib/docker"
      "/var/lib/nixos"
      "/var/lib/sbctl"
    ];
    files = [
      "/etc/machine-id"
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_rsa_key.pub"
    ];
  };


  # Stop sudo from nagging me
  security.sudo.extraConfig = ''
    Defaults lecture = never
  '';


  # Clear root on each boot
  boot.initrd.systemd = {
    enable = true;
    services.rollback = {
      description = "Rollback BTRFS root subvolume to pristine state";
      wantedBy = ["initrd.target"];
      before = ["sysroot.mount"];
      after = ["dev-nvme0n1p3.device" ];
      requires = ["dev-nvme0n1p3.device" ];
      unitConfig.DefaultDependencies = "no";
      serviceConfig.Type = "oneshot";
      script = ''
        # We first mount the btrfs root to /mnt
        # so we can manipulate btrfs subvolumes.

        mkdir -p /mnt
        mount -t btrfs -o subvol=/ /dev/nvme0n1p3 /mnt
  
        # While we're tempted to just delete /root and create
        # a new snapshot from /root-blank, /root is already
        # populated at this point with a number of subvolumes,
        # which makes `btrfs subvolume delete` fail.
        # So, we remove them first.
        #
        # /root contains subvolumes:
        # - /root/var/lib/portables
        # - /root/var/lib/machines
        #
        # I suspect these are related to systemd-nspawn, but
        # since I don't use it I'm not 100% sure.
        # Anyhow, deleting these subvolumes hasn't resulted
        # in any issues so far, except for fairly
        # benign-looking errors from systemd-tmpfiles.
        
        btrfs subvolume list -o /mnt/@root |
        cut -f9 -d' ' |
        while read subvolume; do
          echo "deleting /$subvolume subvolume..."
          btrfs subvolume delete "/mnt/$subvolume"
        done &&
        echo "deleting /root subvolume..." &&
        btrfs subvolume delete /mnt/@root
        
        echo "restoring blank /root subvolume..."
        btrfs subvolume snapshot /mnt/@root-clean /mnt/@root
         
        # Once we're done rolling back to a blank snapshot,
        # we can unmount /mnt and continue on the boot process.
        umount /mnt
      '';
    };
  };
}
