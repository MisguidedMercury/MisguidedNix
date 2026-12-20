# MisguidedNix

Hunter's NixOS configuration: one flake, two machines, on **nixos-unstable**
with the **Denial** Wayland compositor.

| Host | Hardware | GPU module |
| --- | --- | --- |
| `Midra` (formerly Radahn) | Intel CPU + NVIDIA GPU | `hosts/Midra/nvidia.nix` |
| `Malenia` | AMD CPU + Intel Arc GPU | `hosts/Malenia/intel-arc.nix` |

User `mercury`, repo at `~/Projects/MisguidedNix`.

## Layout

```
flake.nix               inputs (nixpkgs unstable, home-manager, disko, denial, droidloom, upaaod), hosts, installer, dev shells
hosts/common/           shared system config
  base.nix              boot, locale, Nix (latest), nh, gc
  user.nix              the mercury account
  denial.nix            Denial + Plugin Manager, Droidloom, UpaAOD, greetd/tuigreet login, Denial cachix
  desktop.nix           audio, Bluetooth, Steam, apps, default applications (Zed for text)
  fonts.nix             only the fonts Denial uses
  keyring.nix           GNOME Keyring + Seahorse for saved passwords and logins
  development.nix       nix-ld for prebuilt toolchains (Flutter, Android SDK, Denial bootstrap)
  disko.nix             shared disk layout (GPT, ESP, LUKS+TPM, Btrfs subvolumes)
hosts/<Host>/           hardware-configuration.nix, GPU module, disko.nix (disk device)
home/                   home-manager for mercury
  shell.nix             zsh + oh-my-zsh, Starship, aliases, eza/bat/zoxide/fzf/direnv
  git.nix               git identity, gh, keyring credential helper
  zed.nix               Zed (default editor) with Rust, Dart/Flutter and Nix LSPs
  development.nix       rustup, Flutter, Android Studio, Nix tools
  denial.nix            the `denial-setup` command
shells/denial.nix       `nix develop .#denial`: Denial/Droidloom build environment
shells/flutter.nix      `nix develop .#flutter`: Flutter Linux desktop builds
pkgs/upaaod.nix         Denial's virtual pet, built from source
scripts/install.sh      the installer behind `nix run .#install`
Wallpapers/             linked to ~/Pictures/Wallpapers
```

## Installing a host

Boot the NixOS minimal ISO in UEFI mode, connect to the network, then:

```sh
git clone https://github.com/MisguidedMercury/MisguidedNix
cd MisguidedNix
lsblk                                   # check the disk in hosts/<Host>/disko.nix
sudo nix --extra-experimental-features 'nix-command flakes' run .#install -- Midra   # or Malenia
```

The installer **wipes the disk** named in `hosts/<Host>/disko.nix`, asks for a
LUKS passphrase, installs, and copies this repo to
`/home/mercury/Projects/MisguidedNix`. Log in as `mercury` with the default
password and change it with `passwd`.

After first boot, let the TPM unlock the disk (the passphrase stays as a fallback):

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/luks
```

To install without encryption, set `encrypt = false` in `hosts/<Host>/disko.nix` first.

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

- **NVIDIA (Midra):** uses the newest driver with NVIDIA's open kernel modules,
  which need a Turing (RTX 20 / GTX 16) or newer GPU. For a GTX 10-series or
  older card set `hardware.nvidia.open = false`. If Midra is a hybrid laptop,
  fill in the PRIME block in `nvidia.nix`.
- **Intel Arc (Malenia):** uses `i915` (right for Alchemist A-series). For
  Battlemage (B-series) set `driver = "xe"` in `intel-arc.nix`.
- **Droidloom:** Google Play is off. Set `programs.droidloom.gapps = true`
  before Android first starts if you want it.
- **Denial cache:** Denial comes prebuilt from `denial.cachix.org`; without
  it a build needs about 64 GiB of free space.
- **stateVersion** is `26.11` because hosts are installed fresh with the
  installer. Don't change it on an installed machine.
