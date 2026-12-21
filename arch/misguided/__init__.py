"""MisguidedNix on Arch: one decman config for Midra and Malenia."""

import socket

from decman.core.error import SourceError

from misguided import commands
from misguided.base import Base, Boot, Repos, Snapshots
from misguided.denial import Denial, Droidloom
from misguided.desktop import Desktop, Fonts, Keyring
from misguided.development import Development, Git, Zed
from misguided.hosts import HOSTS
from misguided.shell import Shell
from misguided.users import users


def apply(decman, hostname: str | None = None) -> None:
    hostname = hostname or socket.gethostname()
    if hostname not in HOSTS:
        raise SourceError(f"No host '{hostname}' in misguided/hosts.py (have: {', '.join(HOSTS)}).")
    host = HOSTS[hostname]

    # Packages go in before files: a config file written first would make pacman
    # stop with "exists in filesystem" when it installs the package owning it.
    # Repos writes pacman.conf in a hook that runs before all of these.
    decman.execution_order = ["pacman", "files", "aur", "systemd"]

    decman.pacman.commands = commands.Pacman()
    # /tmp is RAM on Arch, and Android Studio is too big to build there.
    decman.aur.build_dir = "/var/cache/decman/build"

    decman.modules += [
        Repos(),  # first: its before_update hook makes the other repos usable
        users(),
        Base(host),
        Boot(host),
        Snapshots(),
        *host.modules,
        Desktop(),
        Fonts(),
        Keyring(),
        Denial(),
        Droidloom(),
        Shell(),
        Git(),
        Development(),
        Zed(),
    ]
