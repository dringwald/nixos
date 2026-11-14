{ inputs, ... }:
{
  flake.modules.nixos.base =
    { config, utils, ... }:
    let
      device = config.fileSystems."/".device;
      deviceUnit = "${utils.escapeSystemdPath device}.device";
    in
    {
      imports = [ inputs.impermanence.nixosModules.impermanence ];

      environment.persistence."/persist" = {
        hideMounts = true;
        directories = [
          "/var/lib/nixos"
          # Timer stamps, backlight, random seed and the systemd-creds key (credential.secret).
          # systemd won't read that key through a symlink, so persist the whole directory.
          "/var/lib/systemd"
        ];
        files = [ "/etc/machine-id" ];
      };

      # Each boot: move @root to old_roots/<time>, restore @root from @root-clean, prune old_roots after 30 days
      boot.initrd.systemd.services.rollback = {
        description = "Restore blank root subvolume";
        wantedBy = [ "initrd.target" ];
        requires = [ deviceUnit ];
        # Waits for the hibernation resume check before touching @root
        after = [
          deviceUnit
          "systemd-hibernate-resume.service"
        ];
        before = [ "sysroot.mount" ];
        unitConfig.DefaultDependencies = "no";
        serviceConfig.Type = "oneshot";
        script = ''
          mkdir -p /mnt
          mount -t btrfs -o subvol=/ ${device} /mnt
          mkdir -p /mnt/old_roots

          if [ -e /mnt/@root ]; then
            mv /mnt/@root "/mnt/old_roots/$(date -u +%Y-%m-%dT%H%M%S)"
          fi
          btrfs subvolume snapshot /mnt/@root-clean /mnt/@root

          delete_subvolume_recursively() {
            btrfs subvolume list -o "$1" | cut -f 9- -d ' ' | while read -r sub; do
              delete_subvolume_recursively "/mnt/$sub"
            done
            btrfs subvolume delete "$1"
          }
          cutoff=$(date -u -d '30 days ago' +%Y-%m-%dT%H%M%S)
          shopt -s nullglob
          for old in /mnt/old_roots/*; do
            if [[ "$(basename "$old")" < "$cutoff" ]]; then
              delete_subvolume_recursively "$old"
            fi
          done

          umount /mnt
        '';
      };
    };
}
