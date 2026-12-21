# MisguidedNix

Hunter's NixOS configuration: one flake, two machines, on **nixos-unstable**
with the **Denial** Wayland compositor.

| Host | Hardware | GPU module |
| --- | --- | --- |
| `Midra` (formerly Radahn) | Intel CPU + RTX 3050 Ti Laptop | `hosts/Midra/nvidia.nix` |
| `Malenia` | AMD CPU + Intel Arc B570 | `hosts/Malenia/intel-arc.nix` |

The same setup for Arch Linux, with decman, is in [`arch/`](arch/README.md).

User `mercury`, repo at `~/Projects/MisguidedNix`.

## Layout

```
flake.nix               inputs (nixpkgs unstable, home-manager, disko, denial, droidloom), hosts, installer, dev shells
hosts/common/           shared system config
  base.nix              boot, locale, Nix (latest), nh, gc
  user.nix              the mercury account
  denial.nix            Denial + Plugin Manager, Droidloom, greetd/tuigreet login, Denial cachix
  desktop.nix           audio, Bluetooth, Steam, apps, default applications (Zed for text)
  fonts.nix             only the fonts Denial uses
  keyring.nix           GNOME Keyring + Seahorse for saved passwords and logins
  build-cache.nix       Midra serves its Nix store (Harmonia) so Malenia downloads Denial instead of compiling it
  development.nix       nix-ld for prebuilt toolchains (Flutter, Android SDK, Denial bootstrap)
  disko.nix             shared disk layout (GPT, ESP, Btrfs subvolumes; optional LUKS)
hosts/<Host>/           hardware-configuration.nix, GPU module, disko.nix (disk device)
home/                   home-manager for mercury
  shell.nix             zsh + oh-my-zsh, Starship, aliases, eza/bat/zoxide/fzf/direnv
  git.nix               git identity, gh, keyring credential helper
  zed.nix               Zed (default editor) with Rust, Dart/Flutter and Nix LSPs
  development.nix       rustup, Flutter, Android Studio, Nix tools
  denial.nix            the `denial-setup` command
shells/denial.nix       `nix develop .#denial`: Denial/Droidloom build environment
shells/flutter.nix      `nix develop .#flutter`: Flutter Linux desktop builds
scripts/install.sh      the installer behind `nix run .#install`
Wallpapers/             linked to ~/Pictures/Wallpapers
arch/                   the same two machines on Arch Linux (decman)
```

## Installing a host

Boot the NixOS minimal ISO in UEFI mode, connect to the network, then:

```sh
git clone https://github.com/MisguidedMercury/MisguidedNix
cd MisguidedNix
lsblk                                   # check the disk in hosts/<Host>/disko.nix
sudo nix --extra-experimental-features 'nix-command flakes' run .#install -- Midra   # or Malenia
```

The installer **wipes the disk** named in `hosts/<Host>/disko.nix`, installs
the `<Host>-bootstrap` variant (KDE Plasma instead of Denial, see below),
and copies this repo to
`/home/mercury/Projects/MisguidedNix`. Log in as `mercury` with the default
password and change it with `passwd`.

Disks are not encrypted. To encrypt one (LUKS with TPM unlock), set
`encrypt = true` in `hosts/<Host>/disko.nix` before installing.

## Everyday commands

| Alias | Does |
| --- | --- |
| `update` | rebuild and switch (`nh os switch`) |
| `upgrade` | update all flake inputs, then rebuild |
| `rebuild-test` / `rebuild-boot` | try a build / apply it at next boot |
| `cleanup` | keep the last 5 generations, delete the rest |
| `nixcfg` / `nixedit` | cd into / open this repo in Zed |
| `denial-restore` | `denialctl ui restore`, back to the stock shell |
| `dplug` | `denial-plugins` |

## Denial development in Zed

```sh
denial-setup          # add --fork to fork each repo to your GitHub account
zeditor ~/Projects/Denial/denial
```

`denial-setup` clones `denial`, `denial-plugins`, `denial-apps` and `droidloom`
into `~/Projects/Denial`, and adds a git-ignored `.envrc` (`use flake
~/Projects/MisguidedNix#denial`). Zed loads it through direnv, so rust-analyzer
and the terminal see Denial's toolchain (rustup reads its `rust-toolchain.toml`)
and native libraries. Flutter 3.50 from nixpkgs matches Denial's pinned Flutter
generation, so the Dart language server works on the shell and plugins.

Denial doesn't take pull requests: contributions are GitHub issues, and work on
a fork is linked from an issue as a finding. Plugins are the other way to build
on Denial (`denial-plugins`, see `docs/PLUGIN_DEVELOPMENT.md` in the Denial repo).

## Notes

- **NVIDIA (Midra, RTX 3050 Ti Laptop):** newest driver, open kernel modules,
  PRIME offload. The Intel iGPU runs the desktop; start a game or app on the
  NVIDIA GPU with `nvidia-offload <app>` (Steam: `nvidia-offload %command%`).
  The bus IDs in `nvidia.nix` are the common ones; check them with `lspci`.
- **Intel Arc (Malenia, B570):** Battlemage on the `xe` driver.
- **Droidloom:** Google Play is off. Set `programs.droidloom.gapps = true`
  before Android first starts if you want it.
- **Building Denial:** `denial.cachix.org` currently has no prebuilt Flutter
  engine for recent Denial releases, so the first build compiles it (hours,
  about 64 GiB of free space). That's why fresh installs boot the
  `<Host>-bootstrap` variant with KDE Plasma; run `update` once on the
  installed system to build and switch to Denial, then pick Denial at login.
- **Build sharing (Midra → Malenia):** Midra builds Denial once (`denial-build`)
  and serves its Nix store on port 5000. After its first boot with this config,
  run `cache-key-publish` on Midra, then commit and push
  `hosts/Midra/cache-key.pub`. From then on Malenia pulls from
  `http://midra.local:5000` whenever Midra is on. To install Malenia straight
  to Denial from Midra's cache, run the installer with
  `MIDRA_CACHE=http://<Midra's IP>:5000`.
- **stateVersion** is `26.11` because hosts are installed fresh with the
  installer. Don't change it on an installed machine.
