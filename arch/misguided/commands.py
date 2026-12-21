from decman.plugins import pacman

from misguided.settings import MIRRORLIST


def pinned() -> bool:
    """Whether the mirrorlist points at one day of the Arch Linux Archive."""
    with open(MIRRORLIST, encoding="utf-8") as file:
        return any(
            line.startswith("Server") and "archive.archlinux.org/repos/" in line for line in file
        )


class Pacman(pacman.PacmanCommands):
    def upgrade(self) -> list[str]:
        # On a pinned date, match that date exactly, including downgrades after
        # going back to an older one.
        return ["pacman", "-Syyuu" if pinned() else "-Syu"]
