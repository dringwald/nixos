# NixOS config

Flake for David's machines, tracking nixos-unstable:

- `saulRoad`: headless home server (HP EliteDesk 800 G5 Mini). Runs Incus, Docker, NUT and Cloudflare DDNS.

## Layout

Dendritic pattern (flake-parts + import-tree). Every `.nix` file under `modules/` is a flake-parts module and loads automatically. Paths containing `/_` are skipped; their host imports them as plain NixOS modules (`_hardware.nix`).

- Files add settings to a few named NixOS modules, `flake.modules.nixos.<name>`. Several files can add to one name.
- `base` is what every host gets. Each host has a name of its own for its hardware and services.
- Hosts are assembled in `modules/hosts/<host>/default.nix` from a list of names.
- A host gets a feature by listing its name, so settings are written directly, without custom `enable` options.
- Put a setting in the file of the feature it belongs to, under an existing name. A new name is for a feature set that some host takes as a whole.
- The user `david` is written out by name.

## Impermanence

The root subvolume is restored to a blank snapshot on every boot; state survives only under `/persist`. Anything that writes state needs an `environment.persistence."/persist"` entry in the same file as the feature that creates it. Persist the parent directory for apps that save by renaming a temp file over the original: on a single-file entry that save fails or lands on the wiped root.

On saulRoad, `/home` is a separate subvolume and persists whole.

## Secrets

agenix. `secrets/secrets.nix` lists which keys can decrypt each `.age` file: the user key and the host keys. Hosts decrypt with `/persist/etc/ssh/ssh_host_ed25519_key`. Nix code reaches a secret only through `config.age.secrets.<name>.path`. The user creates and edits secrets (`agenix -e`) and re-encrypts them (`agenix -r`).

## Checking a change

A change is done when every host in `modules/hosts/` evaluates:

    nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath

Flakes only see files git tracks, so `git add` new files first. In the claudebox container, Nix is a rootless static binary in `~/.local/bin` with its store in `~/.local/share/nix/root`: evaluation works, building whole systems there is impractical.

## Deploying

The user deploys on the target host with `_rebuild .` (alias for `sudo nixos-rebuild switch --flake`). Agents finish at a passing evaluation and leave `nixos-rebuild`, `disko`, `sbctl` and `agenix -r` to the user.

## Conventions

- `flake.lock` updates go in their own commit.
- Comments are one or two lines and say what the code does.
