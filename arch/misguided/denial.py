import decman
from decman import File
from decman.plugins import pacman, systemd

from misguided.base import etc


class Denial(decman.Module):
    """Denial from its signed pacman repository (prebuilt), with greetd as the login."""

    def __init__(self):
        super().__init__("denial")

    @pacman.packages
    def packages(self) -> set[str]:
        return {
            "denial",
            "denial-plugin-manager",
            "greetd",
            "greetd-tuigreet",
            "dconf",
            "wl-clipboard",
            # Optional for Denial's Settings, so they must be listed here:
            # decman removes packages that are only optional dependencies.
            "upower",
            "power-profiles-daemon",
            "wireless-regdb",
        }

    @systemd.units
    def units(self) -> set[str]:
        return {"greetd.service", "power-profiles-daemon.service"}

    def files(self) -> dict[str, File]:
        return etc(
            "greetd/config.toml",
            "tmpfiles.d/tuigreet.conf",
            "modules-load.d/i2c-dev.conf",
            "udev/rules.d/45-i2c.rules",
        )


class Droidloom(decman.Module):
    """Android apps in native Wayland windows. First start: `droidloomctl start`."""

    def __init__(self):
        super().__init__("droidloom")

    @pacman.packages
    def packages(self) -> set[str]:
        # For Google Play, add "droidloom-gapps" before Android first starts.
        return {"droidloom-runtime", "droidloom-image"}
