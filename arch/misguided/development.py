import json
import os
import re

import decman
from decman import File
from decman.plugins import aur, pacman

from misguided.settings import HOME, USER


class Git(decman.Module):
    def __init__(self):
        super().__init__("git")

    @pacman.packages
    def packages(self) -> set[str]:
        return {"git", "github-cli", "lazygit"}

    def files(self) -> dict[str, File]:
        return {
            f"{HOME}/.config/git/config": File(source_file="./files/home/gitconfig", owner=USER)
        }


class Development(decman.Module):
    """Rust, Flutter and the libraries Denial builds against."""

    def __init__(self):
        super().__init__("development")

    @pacman.packages
    def packages(self) -> set[str]:
        return {
            # Rust (rustup reads each project's rust-toolchain.toml)
            "rustup",
            "clang",
            "mold",
            "lldb",
            # Flutter
            "android-tools",
            "jdk17-openjdk",
            "chromium",
            "cmake",
            "ninja",
            "gtk3",
            # Building Denial (the rest comes with Denial itself)
            "python",
            "wayland-protocols",
            "vulkan-headers",
            # Command line tools
            "ripgrep",
            "fd",
            "jq",
            "go-yq",
            "btop",
        }

    @aur.packages
    def aur_packages(self) -> set[str]:
        return {"flutter-bin", "android-studio", "claude-code"}

    def files(self) -> dict[str, File]:
        return {
            "/usr/local/bin/denial-setup": File(
                source_file="./files/bin/denial-setup", permissions=0o755
            )
        }

    def on_enable(self, store):
        for command in (
            ["rustup", "default", "stable"],
            ["rustup", "component", "add", "rust-analyzer", "clippy", "rustfmt"],
        ):
            decman.prg(command, user=USER, mimic_login=True, check=False)


class Zed(decman.Module):
    """Zed, the default editor. Its settings stay editable from Zed's own UI."""

    SETTINGS = f"{HOME}/.config/zed/settings.json"

    def __init__(self):
        super().__init__("zed")

    @pacman.packages
    def packages(self) -> set[str]:
        return {
            "zed",
            "bash-language-server",
            "shellcheck",
            "shfmt",
            "taplo-cli",
            "yaml-language-server",
        }

    def after_update(self, store):
        # The repo's settings win; anything else you set in Zed is kept.
        with open("./files/home/zed-settings.json", encoding="utf-8") as file:
            wanted = json.load(file)

        current = {}
        if os.path.exists(self.SETTINGS):
            with open(self.SETTINGS, encoding="utf-8") as file:
                current = parse_jsonc(file.read())

        merged = merge(current, wanted)
        if merged != current:
            File(content=json.dumps(merged, indent=2) + "\n", owner=USER).copy_to(self.SETTINGS)


def parse_jsonc(text: str) -> dict:
    """Parses JSON with comments and trailing commas, which Zed allows."""
    string = r'"(?:\\.|[^"\\])*"'
    text = re.sub(
        rf"({string})|//[^\n]*|/\*.*?\*/", lambda m: m.group(1) or "", text, flags=re.DOTALL
    )
    text = re.sub(rf"({string})|,(?=\s*[}}\]])", lambda m: m.group(1) or "", text)
    return json.loads(text) if text.strip() else {}


def merge(current: dict, wanted: dict) -> dict:
    result = dict(current)
    for key, value in wanted.items():
        if isinstance(value, dict) and isinstance(result.get(key), dict):
            value = merge(result[key], value)
        result[key] = value
    return result
