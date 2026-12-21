import os

import decman
from decman import File
from decman.plugins import aur, pacman, systemd

SIGNING_KEY = "AE4108FA5E91E26BE0EE331E0F5B3AD16E023091"  # Denial and Droidloom


def etc(*paths: str, **kwargs) -> dict[str, File]:
    """Files copied from files/etc/ to the same path under /etc."""
    return {f"/etc/{path}": File(source_file=f"./files/etc/{path}", **kwargs) for path in paths}


class Repos(decman.Module):
    """pacman's repositories: Arch (pinned by the mirrorlist), Denial and Droidloom."""

    def __init__(self):
        super().__init__("repos")

    def files(self) -> dict[str, File]:
        return etc("pacman.conf", "pacman.d/mirrorlist")

    def before_update(self, store):
        # Runs before the pacman step, so a repository added here works in the
        # same run that installs packages from it.
        known = decman.prg(["pacman-key", "--list-keys", SIGNING_KEY], pty=False, check=False)
        if SIGNING_KEY not in known.replace(" ", ""):
            decman.prg(["pacman-key", "--add", "./files/denial-repo-key.asc"], pty=False)
            decman.prg(["pacman-key", "--lsign-key", SIGNING_KEY], pty=False)

        for path, file in self.files().items():
            file.copy_to(path)

        repos = decman.prg(["pacman-conf", "--repo-list"], pty=False).split()
        if not all(os.path.exists(f"/var/lib/pacman/sync/{repo}.db") for repo in repos):
            decman.prg(["pacman", "-Sy"])  # decman follows with a full upgrade


class Base(decman.Module):
    def __init__(self, host):
        super().__init__("base")
        self._host = host

    @pacman.packages
    def packages(self) -> set[str]:
        return {
            "base",
            "base-devel",
            "linux",
            "linux-firmware",
            self._host.microcode,
            "btrfs-progs",
            "dosfstools",
            "networkmanager",
            "nftables",
            "zram-generator",
            "pacman-contrib",  # paccache
            "fwupd",
            "avahi",
            "nss-mdns",
            "man-db",
            "man-pages",
            "less",
            "nano",
        }

    @aur.packages
    def aur_packages(self) -> set[str]:
        return {"decman"}

    @systemd.units
    def units(self) -> set[str]:
        return {
            "NetworkManager.service",
            "systemd-timesyncd.service",
            "nftables.service",
            "avahi-daemon.service",
            "fstrim.timer",
            "paccache.timer",
            "fwupd-refresh.timer",
        }

    def files(self) -> dict[str, File]:
        return {
            **etc(
                "locale.gen",
                "locale.conf",
                "vconsole.conf",
                "nftables.conf",
                "nsswitch.conf",
                "systemd/zram-generator.conf",
            ),
            **etc("sudoers.d/10-wheel", permissions=0o440),
            "/usr/local/bin/misguided": File(
                source_file="./files/bin/misguided", permissions=0o755
            ),
        }

    def symlinks(self) -> dict[str, str]:
        return {"/etc/localtime": "/usr/share/zoneinfo/America/Chicago"}

    def on_change(self, store):
        decman.prg(["locale-gen"], pty=False)


class Boot(decman.Module):
    """GRUB on the EFI partition, kernels in /boot on Btrfs.

    Kernels are therefore part of each snapshot, so an old snapshot boots with
    the kernel that matches its modules, while GRUB itself never rolls back.
    """

    def __init__(self, host):
        super().__init__("boot")
        self._host = host

    @pacman.packages
    def packages(self) -> set[str]:
        return {"grub", "efibootmgr", "mkinitcpio", "grub-btrfs", "inotify-tools"}

    @systemd.units
    def units(self) -> set[str]:
        return {"grub-btrfsd.service"}  # adds new snapshots to the boot menu

    def files(self) -> dict[str, File]:
        return etc(
            "mkinitcpio.conf",
            "default/grub",
            "default/grub-btrfs/config",
            "pacman.d/hooks/90-grub-install.hook",
        )

    def file_variables(self) -> dict[str, str]:
        return {
            "%INITRAMFS_MODULES%": self._host.initramfs_modules,
            "%KERNEL_PARAMS%": self._host.kernel_params,
        }

    def on_change(self, store):
        decman.prg(["mkinitcpio", "-P"])
        decman.prg(["grub-mkconfig", "-o", "/efi/grub/grub.cfg"])


class Snapshots(decman.Module):
    """A snapshot before and after every pacman transaction, for `misguided rollback`."""

    def __init__(self):
        super().__init__("snapshots")

    @pacman.packages
    def packages(self) -> set[str]:
        return {"snapper", "snap-pac"}

    @systemd.units
    def units(self) -> set[str]:
        return {"snapper-cleanup.timer"}

    def files(self) -> dict[str, File]:
        return etc("snapper/configs/root", "conf.d/snapper", permissions=0o640)
