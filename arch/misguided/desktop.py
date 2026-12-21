import decman
from decman import Directory, File
from decman.plugins import aur, pacman, systemd

from misguided.base import etc
from misguided.settings import HOME, USER


class Desktop(decman.Module):
    def __init__(self):
        super().__init__("desktop")

    @pacman.packages
    def packages(self) -> set[str]:
        return {
            # Audio
            "pipewire",
            "pipewire-alsa",
            "pipewire-pulse",
            "lib32-pipewire",
            "wireplumber",
            "rtkit",
            # Bluetooth, printing
            "bluez",
            "bluez-utils",
            "cups",
            # Apps
            "steam",
            "discord",
            "firefox",
            "kitty",
            "nautilus",
            "loupe",
            "mediawriter",
            "fastfetch",
            "unzip",
            "unrar",
        }

    @aur.packages
    def aur_packages(self) -> set[str]:
        return {"protonplus"}

    @systemd.units
    def units(self) -> set[str]:
        return {"bluetooth.service", "cups.socket"}

    def files(self) -> dict[str, File]:
        return etc("environment", "xdg/mimeapps.list")

    def directories(self) -> dict[str, Directory]:
        return {
            f"{HOME}/Pictures/Wallpapers": Directory(
                source_directory="../Wallpapers", bin_files=True, owner=USER
            )
        }


class Fonts(decman.Module):
    """Only the fonts Denial and the tools here use."""

    def __init__(self):
        super().__init__("fonts")

    @pacman.packages
    def packages(self) -> set[str]:
        return {"noto-fonts", "noto-fonts-emoji", "ttf-jetbrains-mono-nerd"}

    def files(self) -> dict[str, File]:
        return etc("fonts/local.conf")


class Keyring(decman.Module):
    """GNOME Keyring as the Secret Service, unlocked by the login password."""

    def __init__(self):
        super().__init__("keyring")

    @pacman.packages
    def packages(self) -> set[str]:
        return {"gnome-keyring", "libsecret", "seahorse"}

    def files(self) -> dict[str, File]:
        return etc("pam.d/greetd", "pam.d/login")
