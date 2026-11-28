# Installing framework

This wipes the 2280 NVMe drive. Windows on the 2230 drive stays bootable from the firmware boot menu (F12). You need a USB stick with the NixOS unstable installer (minimal ISO is enough) and a second stick or other place for backups.

## 1. Before wiping

1. From the current OS, back up anything you want to keep, including your SSH key (`~/.ssh/id_ed25519` and `.pub`, comment "Framework"). That key decrypts every secret in this repo and is the only way into the new system until it's installed.
2. In Windows, in an admin terminal:
   - If `manage-bde -status C:` shows protection on, save the recovery key (`manage-bde -protectors -get C:`, or aka.ms/myrecoverykey) somewhere off this laptop. Then suspend BitLocker until you resume it: `manage-bde -protectors -disable C: -RebootCount 0`. The next step changes the Secure Boot keys the TPM checks, and without this Windows asks for the recovery key.
   - Optional: keep the hardware clock in UTC like NixOS does, so the time doesn't jump when you switch: `reg add "HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /d 1 /t REG_DWORD /f`
3. In the BIOS (F2):
   - Set an administrator password, so Secure Boot can't be switched off without it.
   - Secure Boot → "Erase all Secure Boot Settings". This puts the firmware in Setup Mode: the installer boots, and lanzaboote enrolls its own keys on first boot.
4. Boot the installer.

## 2. In the installer

Connect to Wi-Fi with `nmtui`, then restore the SSH key and clone the repo:

```sh
mkdir -p ~/.ssh && cp /path/to/backup/id_ed25519* ~/.ssh/ && chmod 600 ~/.ssh/id_ed25519
git clone git@github.com:dringwald/nixos.git && cd nixos
alias nix='nix --extra-experimental-features "nix-command flakes"'
```

### Host key and secrets

```sh
ssh-keygen -t ed25519 -N "" -C root@framework -f /tmp/ssh_host_ed25519_key
cat /tmp/ssh_host_ed25519_key.pub
```

In `secrets/secrets.nix`, uncomment `framework` with that key and add it to `userpassword.age` and `winapps_rdp_password.age`. Then re-encrypt:

```sh
(cd secrets && nix run github:ryantm/agenix -- -r)
```

Don't skip this. Without it the new system can't decrypt your password at boot, and root has no password, so you can't log in.

### Disk

Find the 2280 drive by its size and model. `nvme0n1`/`nvme1n1` can swap between boots, so use its `/dev/disk/by-id/nvme-…` path. Put that path in `modules/hosts/framework/_disko.nix` (`device`); disko only touches that drive.

```sh
lsblk -d -o NAME,SIZE,MODEL
ls -l /dev/disk/by-id/ | grep nvme
DISK=/dev/disk/by-id/nvme-...   # the 2280 drive
```

Partition, encrypt, format and mount. This asks for the new LUKS passphrase:

```sh
sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount --flake .#framework
```

Compare `nixos-generate-config --show-hardware-config --no-filesystems` with `_hardware.nix` and add any kernel modules it lists that are missing.

### Persisted files

uid 1000 and gid 100 are what NixOS gives the first normal user and the `users` group.

```sh
sudo install -d -m 755 /mnt/persist/etc/ssh
sudo install -m 600 /tmp/ssh_host_ed25519_key /mnt/persist/etc/ssh/
sudo install -m 644 /tmp/ssh_host_ed25519_key.pub /mnt/persist/etc/ssh/
sudo systemd-machine-id-setup --root=/mnt/persist

sudo install -d -o 1000 -g 100 -m 700 /mnt/persist/home/david /mnt/persist/home/david/.ssh
sudo install -o 1000 -g 100 -m 600 ~/.ssh/id_ed25519 /mnt/persist/home/david/.ssh/
sudo install -o 1000 -g 100 -m 644 ~/.ssh/id_ed25519.pub /mnt/persist/home/david/.ssh/
sudo install -d -o 1000 -g 100 /mnt/persist/home/david/dev
sudo cp -a . /mnt/persist/home/david/dev/nixos && sudo chown -R 1000:100 /mnt/persist/home/david/dev
```

### Install

```sh
sudo nixos-install --flake .#framework --no-root-passwd
```

lanzaboote doesn't create a firmware boot entry, and Windows Boot Manager already has one, so the laptop would keep starting Windows. That would also skip the Secure Boot key enrollment, which happens in NixOS's boot menu. Add a NixOS entry; efibootmgr puts it first in the boot order:

```sh
sudo efibootmgr --create --disk "$DISK" --part 1 --label NixOS --loader '\EFI\systemd\systemd-bootx64.efi'
```

Reboot and remove the USB stick.

## 3. First boot

1. Enter the LUKS passphrase. lanzaboote generates Secure Boot keys, prepares them for enrollment (with Microsoft's and the firmware's built-in keys) and reboots. On the next boot the firmware takes the keys and Secure Boot is on. Expect to type the passphrase each time.
2. Log in at Noctalia Greeter with your usual password.
3. Check `bootctl status` shows Secure Boot enabled.
4. Commit and push the host key change from `~/dev/nixos`.
5. Run `fprintd-enroll` (fingerprint works for sudo and the lock screen), connect Wi-Fi from Noctalia (Mod+S), run `gh auth login`, and sign in to Bitwarden.
6. Boot Windows once from the firmware boot menu (F12 → Windows Boot Manager). It runs under Secure Boot because Microsoft's keys were enrolled. If BitLocker is on, resume it in an admin terminal: `manage-bde -protectors -enable C:`. It now trusts the new keys. If Windows asks for the recovery key instead, enter it once.

Windows updates sometimes move Windows Boot Manager back to the top of the boot order. If the laptop starts booting Windows by default, move NixOS back up in the BIOS (F2 → Boot).

## 4. Windows VM for WinApps

1. `sudo virsh net-autostart default && sudo virsh net-start default`
2. In virt-manager, create the VM as described in WinApps' [libvirt guide](https://github.com/winapps-org/winapps/blob/main/docs/libvirt.md): name it `RDPWindows`, install Windows 11 Pro, and create a local account `david` with a password.
3. Store that password: `cd ~/dev/nixos/secrets && agenix -e winapps_rdp_password.age`, then `_rebuild ~/dev/nixos`.
4. Run `winapps-setup` and pick the apps to add to the launcher.

WinApps shares your whole home folder with Windows, which is how Linux files open in Windows apps. Anything running in the VM can read it.
