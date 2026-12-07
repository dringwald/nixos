# Installing chadley

This wipes the NUC's M.2 SSD. You need a USB stick with the NixOS unstable installer (minimal ISO), a wired network, and a monitor and keyboard for the install. After that the NUC runs headless and you reach it over SSH from the laptop.

## 1. BIOS (F2)

- Secure Boot: erase the Secure Boot keys so the firmware is in Setup Mode. lanzaboote enrolls its own keys on first boot.
- Thunderbolt security: pick the level where the OS authorizes devices, not legacy/no security. `boltctl` enrolls the eGPU later.
- Power: set the action after a power failure to power on, so the NUC comes back without a button press.

## 2. In the installer

Restore the SSH key from the laptop (comment "Framework") and clone the repo:

```sh
mkdir -p ~/.ssh && cp /path/to/backup/id_ed25519* ~/.ssh/ && chmod 600 ~/.ssh/id_ed25519
git clone git@github.com:dringwald/nixos.git && cd nixos
alias nix='nix --extra-experimental-features "nix-command flakes"'
```

### Host key and secrets

```sh
ssh-keygen -t ed25519 -N "" -C root@chadley -f /tmp/ssh_host_ed25519_key
cat /tmp/ssh_host_ed25519_key.pub
```

In `secrets/secrets.nix`, uncomment `chadley` with that key and add it to `userpassword.age`. Then re-encrypt:

```sh
(cd secrets && nix run github:ryantm/agenix -- -r)
```

Without this the NUC can't decrypt your password at boot: SSH still lets you in, but sudo doesn't.

### Disk

Find the SSD's `/dev/disk/by-id/…` path and put it in `modules/hosts/chadley/_disko.nix` (`device`):

```sh
lsblk -d -o NAME,SIZE,MODEL
ls -l /dev/disk/by-id/ | grep -v part
```

Partition, format and mount:

```sh
sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount --flake .#chadley
```

Compare `nixos-generate-config --show-hardware-config --no-filesystems` with `_hardware.nix` and add any kernel modules it lists that are missing.

### Persisted files

`/home` is wiped with the root, so the repo goes in the persisted `~/dev/nixos`.

```sh
sudo install -d -m 755 /mnt/persist/etc/ssh
sudo install -m 600 /tmp/ssh_host_ed25519_key /mnt/persist/etc/ssh/
sudo install -m 644 /tmp/ssh_host_ed25519_key.pub /mnt/persist/etc/ssh/
sudo systemd-machine-id-setup --root=/mnt/persist

sudo install -d -o 1000 -g 100 -m 700 /mnt/persist/home/david /mnt/persist/home/david/dev
sudo cp -a . /mnt/persist/home/david/dev/nixos && sudo chown -R 1000:100 /mnt/persist/home/david/dev
```

### Install

```sh
sudo nixos-install --flake .#chadley --no-root-passwd
```

Reboot and remove the USB stick. lanzaboote generates and enrolls the Secure Boot keys, then reboots once more on its own.

## 3. First boot

1. From the laptop, `ssh david@<chadley-ip>`. Check `bootctl status` shows Secure Boot enabled.
2. Commit and push the `secrets/` change from `~/dev/nixos`.
3. Power on the eGPU and connect it. Enroll it so it's authorized on every boot: `boltctl list`, then `sudo boltctl enroll --policy auto <uuid>`.
4. The GPU appears and llama.cpp starts. `journalctl -u llama-cpp` should list the RX 7900 XT (ROCm, gfx1100), not just the CPU.
5. On first start llama.cpp downloads the model set in `hf-repo` (about 16 GB) to `/var/lib/llama-cpp/hf`. Follow it with `journalctl -fu llama-cpp`. Home Assistant needs a model that supports tools.
6. Give the NUC a fixed address with a DHCP reservation on the router.

Clients use the OpenAI API at `http://<chadley-ip>:8080/v1` with any API key. llama.cpp has no Ollama API, so Home Assistant needs an integration that takes a custom OpenAI base URL (e.g. Extended OpenAI Conversation from HACS) instead of the Ollama integration.

The API has no authentication. Anything on the LAN can use it, so don't forward port 8080 on the router.

If the eGPU was off or unplugged at boot, llama.cpp starts when it appears. If it still runs on the CPU, `sudo systemctl restart llama-cpp`.
