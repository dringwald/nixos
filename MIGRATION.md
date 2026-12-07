# Migrating chadley and saulRoad to a wiped /home

`/home` no longer has its own `@home` subvolume on chadley and saulRoad. It sits on the root and is wiped on every boot. Only the paths listed in `home.persistence."/persist"` survive. Run these steps on each server before you deploy this change.

## 1. Copy persisted files into /persist

```sh
mv ~/nixos ~/dev/nixos            # repo must live under the persisted ~/dev
[ -f ~/.claude.json ] && mv ~/.claude.json ~/.claude/   # where CLAUDE_CONFIG_DIR now looks
cd ~ && sudo install -d -o david -g users -m 700 /persist/home/david
sudo cp -a --parents dev .ssh .claude .local/state/zsh .local/share/zoxide /persist/home/david/   # drop any that don't exist
```

Check the home folder for anything else you want to keep. On saulRoad, look for the docker compose files. On chadley, models downloaded with `hf` are in `~/.cache/huggingface`. Move those under `~/dev` or add a persistence entry for them.

## 2. Deploy and reboot

```sh
sudo nixos-rebuild boot --flake ~/dev/nixos#<host> && sudo reboot
```

Use `boot`, not `switch`. A `switch` tries to unmount `/home` while you are logged in under it.

## 3. Delete the old subvolume

The `@home` subvolume is left untouched, so nothing is lost if a file was missed. Once everything looks right, delete it:

```sh
sudo mount -o subvol=/ "$(findmnt -no SOURCE /persist | sed 's/\[.*//')" /mnt
sudo btrfs subvolume delete /mnt/@home
sudo umount /mnt
```
