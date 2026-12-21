# MisguidedNix on Arch

The same two machines and the same Denial desktop as the NixOS config, on Arch
Linux with [decman](https://github.com/kiviktnm/decman). The NixOS config in
the rest of this repo is untouched.

| NixOS | Here |
| --- | --- |
| modules under `hosts/` and `home/` | Python modules in `misguided/`, config files in `files/` |
| `flake.lock` | the date in `files/etc/pacman.d/mirrorlist` |
| `nh os switch` (`update`) | `misguided update` (also `update`): pull, snapshot, apply |
| `nh os switch --update` (`upgrade`) | `misguided upgrade` (also `upgrade`): newer packages, commit, push |
| booting an older generation | the *Snapshots* entry in the boot menu |
| making that generation permanent | `misguided rollback <number>` |

## Keeping the machines in sync

Commit a change on one machine, push it, and run `update` on the other. Arch
packages come from one day of the [Arch Linux Archive](https://archive.archlinux.org),
so both machines get the same versions until one of them runs `upgrade`.

Not pinned, so they can differ until both machines have updated: Denial and
Droidloom (their own repositories), and AUR packages.

**decman removes what isn't listed.** A package you install by hand with
`pacman -S` is gone after the next `update` unless you add it to a module.
`misguided check` (also `rebuild-test`) shows what would change.

## Installing

Boot the Arch ISO in UEFI mode, connect to the network, and check the disk in
`hosts/<Host>.conf` with `lsblk`. The installer **erases that disk**.

```sh
pacman -Sy git
git clone https://github.com/MisguidedMercury/MisguidedNix
MisguidedNix/arch/install.sh Malenia      # or Midra
```

Reboot, log in as `mercury` (use `nmtui` for Wi-Fi), then:

```sh
~/Projects/MisguidedNix/arch/bootstrap.sh
```

That installs decman and applies the config. Reboot into Denial. Denial comes
prebuilt from its own signed repository, so nothing compiles for hours and the
Midra-to-Malenia build cache isn't needed.

Turn Secure Boot off first: this boot loader isn't signed.

## Rolling back

A snapshot is taken before each `update` and around every pacman transaction.

- **It still boots:** `misguided snapshots`, `misguided rollback <number>`, reboot.
- **It doesn't:** pick a snapshot under *Snapshots* in the boot menu, log in,
  and run the same two commands there.

`/home`, logs and Android's storage are not rolled back. Revert the change in
the repo as well, or the next `update` applies it again.

## Layout

```
source.py              what decman runs
misguided/hosts.py     what differs between Midra and Malenia
misguided/hardware.py  Intel Arc, NVIDIA hybrid graphics
misguided/base.py      repositories, services, boot loader, snapshots
misguided/denial.py    Denial, Droidloom, greetd login
misguided/desktop.py   audio, apps, fonts, keyring
misguided/shell.py     zsh, Starship and command line tools
misguided/development.py  git, Rust, Flutter, Zed
files/                 the config files these install
install.sh, bootstrap.sh  a fresh install
```

## Different from the NixOS config

- GRUB instead of systemd-boot, because it can list and boot Btrfs snapshots.
- No disk encryption option.
- The Nix language servers, `nh` and the `nix develop` shells are gone. The
  libraries for building Denial are installed system-wide instead.
- decman copies config files rather than linking them: edit them here, not in
  place, or the next `update` overwrites your change. Zed is the exception:
  its settings are merged, so what you change in Zed stays unless this repo
  sets the same key.
