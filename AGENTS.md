# NixOS config

Flake for David's machines, tracking nixos-unstable:

- `saulRoad`: headless home server (HP EliteDesk 800 G5 Mini). Runs Incus, Docker, NUT and Cloudflare DDNS.
- `framework`: Framework 16 laptop (Ryzen 7 7840HS). LUKS, hibernation, Umbriel + Noctalia, home-manager, Steam, WinApps. Reinstalling or setting up a new disk: follow `modules/hosts/framework/INSTALL.md`.
- `nuc`: headless LLM server (Intel NUC8i3BEK, 8 GB RAM) with an RX 7900 XT eGPU over Thunderbolt. Runs llama.cpp (llama-server, ROCm) for Home Assistant and other LAN apps. Installing: follow `modules/hosts/nuc/INSTALL.md`.

## Layout

Dendritic pattern (flake-parts + import-tree). Every `.nix` file under `modules/` is a flake-parts module and loads automatically. Paths containing `/_` are skipped; their host imports them as plain NixOS modules (`_hardware.nix`, `_disko.nix`).

- Files add settings to a few named modules: `flake.modules.nixos.<name>` and, for the laptop's user, `flake.modules.homeManager.<name>`. Several files can add to one name, and a feature's NixOS and home-manager parts live in the same file.
- `base` is what every host gets. Each host has a name of its own for its hardware and services. `desktop`, `dev`, `gaming` and `winapps` are feature sets; `server` (SSH) is for the headless hosts.
- Hosts are assembled in `modules/hosts/<host>/default.nix` from a list of names; the framework host also lists the home-manager names.
- A host gets a feature by listing its name, so settings are written directly, without custom `enable` options.
- Put a setting in the file of the feature it belongs to, under an existing name. A new name is for a feature set that some host takes as a whole.
- The user `david` is written out by name. Home-manager modules reach system values through `osConfig`.

## Impermanence

The root subvolume is restored to a blank snapshot on every boot; the old root is kept in `old_roots/` for 30 days. State survives only under `/persist`. Anything that writes state needs a persistence entry in the same file as the feature that creates it: `environment.persistence."/persist"` for system paths, `home.persistence."/persist"` (relative to home) for the laptop's user files. Persist the parent directory for apps that save by renaming a temp file over the original: on a single-file entry that save fails or lands on the wiped root.

On saulRoad and nuc, `/home` is a separate subvolume and persists whole. On framework, `/home` is wiped with the root.

## Secrets

agenix. `secrets/secrets.nix` lists which keys can decrypt each `.age` file: the user key and the host keys that need it. Hosts decrypt with `/persist/etc/ssh/ssh_host_ed25519_key`. Nix code reaches a secret only through `config.age.secrets.<name>.path`. The user creates and edits secrets (`agenix -e`) and re-encrypts them (`agenix -r`).

## Checking a change

A change is done when every host in `modules/hosts/` evaluates:

    nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath

Flakes only see files git tracks, so `git add` new files first. In the claudebox container, Nix is a rootless static binary in `~/.local/bin` with its store in `~/.local/share/nix/root`. It evaluates and fetches from the binary cache, but can't build (no sandbox namespaces). To test a config file, fetch the tool and run its validator, e.g. `nix shell .#nixosConfigurations.framework.pkgs.umbriel -c umbriel config validate -c modules/desktop/umbriel.toml`.

## Deploying

The user deploys on the target host with `_rebuild <repo>` (alias for `sudo nixos-rebuild switch --flake`). Agents finish at a passing evaluation and leave `nixos-rebuild`, `disko`, `sbctl` and `agenix -r` to the user.

## Gotchas

- The rollback service runs after `systemd-hibernate-resume.service`. Wiping `@root` before a hibernated laptop resumes corrupts its filesystem, so that ordering stays.
- Noctalia settings changed in its own UI go to `~/.local/state/noctalia/settings.toml` and override the Nix-set `config.toml`.
- On the laptop, `~/.config/umbriel/config.toml` links to `~/dev/nixos/modules/desktop/umbriel.toml`, so edits apply live without a rebuild.
- Claude Code on the laptop runs with `CLAUDE_CONFIG_DIR=~/.claude`, which keeps `.claude.json` inside the persisted folder.

## Conventions

- `flake.lock` updates go in their own commit.
- Comments are one or two lines and say what the code does.
