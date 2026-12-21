#!/usr/bin/env bash
# Installs decman on a fresh Arch system and applies this config for the first
# time. Run as your user after install.sh and a reboot.
set -euo pipefail

ARCH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIGNING_KEY=AE4108FA5E91E26BE0EE331E0F5B3AD16E023091 # Denial and Droidloom

die() {
  echo "bootstrap.sh: $*" >&2
  exit 1
}

[[ "$(id -un)" == mercury ]] || die "run this as mercury, not root"
[[ "$ARCH_DIR" == "$HOME/Projects/MisguidedNix/arch" ]] || die "the repo must be at ~/Projects/MisguidedNix"
[[ -f "$ARCH_DIR/hosts/$(cat /etc/hostname).conf" ]] || die "unknown host '$(cat /etc/hostname)'"
findmnt /.snapshots > /dev/null && findmnt /efi > /dev/null \
  || die "this disk isn't laid out by install.sh (needs /.snapshots and /efi)"

echo "==> Adding the Denial and Droidloom repositories"
sudo pacman-key --add "$ARCH_DIR/files/denial-repo-key.asc"
sudo pacman-key --lsign-key "$SIGNING_KEY"
sudo install -m 644 "$ARCH_DIR/files/etc/pacman.conf" /etc/pacman.conf
sudo install -m 644 "$ARCH_DIR/files/etc/pacman.d/mirrorlist" /etc/pacman.d/mirrorlist
sudo pacman -Syyuu --needed base-devel git

if ! command -v decman > /dev/null; then
  echo "==> Building decman from the AUR"
  build="$(mktemp -d)"
  trap 'rm -rf "$build"' EXIT
  git clone https://aur.archlinux.org/decman.git "$build/decman"
  less "$build/decman/PKGBUILD"
  read -r -p "Build and install this package? [y/N] " answer
  [[ "$answer" == [yY] ]] || die "cancelled"
  (cd "$build/decman" && makepkg --syncdeps --install)
fi

echo "==> Applying the config"
sudo decman --source "$ARCH_DIR/source.py"

# The boot menu only gets its Snapshots entry if one exists when it's generated.
sudo snapper -c root create --userdata important=yes --description "fresh install"
sudo grub-mkconfig -o /efi/grub/grub.cfg

echo
echo "Done. Reboot and choose Denial at the login screen."
echo "Then: gh auth login, and denial-setup if you work on Denial."
