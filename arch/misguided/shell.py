import decman
from decman import File
from decman.plugins import aur, pacman

from misguided.settings import HOME, USER


class Shell(decman.Module):
    def __init__(self):
        super().__init__("shell")

    @pacman.packages
    def packages(self) -> set[str]:
        return {
            "zsh",
            "zsh-autosuggestions",
            "zsh-completions",
            "zsh-syntax-highlighting",
            "starship",
            "eza",
            "bat",
            "fzf",
            "zoxide",
            "direnv",
        }

    @aur.packages
    def aur_packages(self) -> set[str]:
        return {"oh-my-zsh-git"}

    def files(self) -> dict[str, File]:
        return {
            f"{HOME}/{target}": File(source_file=f"./files/home/{source}", owner=USER)
            for target, source in {
                ".zshenv": "zshenv",
                ".zshrc": "zshrc",
                ".config/starship.toml": "starship.toml",
                ".config/direnv/direnv.toml": "direnv.toml",
            }.items()
        }
