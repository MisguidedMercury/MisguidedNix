#!/usr/bin/env bash
# MisguidedNix declarative installer.
#
# From the NixOS live ISO, in a clone of this repo:
#   sudo nix --extra-experimental-features 'nix-command flakes' run .#install -- Midra
#
# Malenia can install the full system (Denial included) straight from Midra's
# binary cache instead of the Plasma bootstrap. Midra must be on and serving,
# hosts/Midra/cache-key.pub must be committed, and you pass Midra's address
# (the live USB can't resolve midra.local):
#   sudo MIDRA_CACHE=http://192.168.1.50:5000 nix ... run .#install -- Malenia
#
# Run directly (bash scripts/install.sh) it needs disko, jq and git on PATH;
# `nix run .#install` provides them.
set -euo pipefail

HOSTS="Midra Malenia"
HOST="${1:-}"
FLAKE="${2:-.}"
USER_NAME="mercury"
DEST_REL="home/${USER_NAME}/Projects/MisguidedNix"

usage() {
  echo "Usage: misguided-install <host> [flake-uri]"
  echo ""
  echo "Hosts: ${HOSTS}"
  echo ""
  echo "Example (from a clone of the repo on the live ISO):"
  echo "  sudo nix --extra-experimental-features 'nix-command flakes' run .#install -- Malenia"
}

if [ -z "${HOST}" ]; then
  usage
  exit 1
fi

case " ${HOSTS} " in
  *" ${HOST} "*) ;;
  *)
    echo "Error: unknown host '${HOST}'." >&2
    usage
    exit 1
    ;;
esac

if [ "$(id -u)" -ne 0 ]; then
  echo "Error: misguided-install must be run as root (or via sudo)." >&2
  exit 1
fi

if [ ! -d /sys/firmware/efi ]; then
  echo "Error: the live ISO was not booted in UEFI mode; systemd-boot needs UEFI." >&2
  exit 1
fi

export NIX_CONFIG="experimental-features = nix-command flakes
extra-substituters = https://denial.cachix.org
extra-trusted-public-keys = denial.cachix.org-1:wd8YTnvPmugFrtdMJWtR1XdVknR3/g2nmBJkT+vAruo="

# Use Midra's cache for other hosts when it's reachable and trusted.
TARGET="${HOST}-bootstrap"
KEY_FILE="${FLAKE}/hosts/Midra/cache-key.pub"
if [ "${HOST}" != "Midra" ] && [ -n "${MIDRA_CACHE:-}" ]; then
  if [ ! -f "${KEY_FILE}" ]; then
    echo "Warning: ${KEY_FILE} is missing; run cache-key-publish on Midra and push it. Using the bootstrap install." >&2
  elif curl -sf -m 5 "${MIDRA_CACHE}/nix-cache-info" >/dev/null; then
    NIX_CONFIG="${NIX_CONFIG}
extra-substituters = ${MIDRA_CACHE}
extra-trusted-public-keys = $(cat "${KEY_FILE}")"
    export NIX_CONFIG
    TARGET="${HOST}"
    echo "--> Midra's cache at ${MIDRA_CACHE} is reachable: installing the full ${HOST} system."
  else
    echo "Warning: can't reach ${MIDRA_CACHE}; using the bootstrap install." >&2
  fi
fi

echo "--> Reading the disk layout of ${HOST}..."
DISK="$(nix eval --raw "${FLAKE}#nixosConfigurations.${HOST}.config.disko.devices.disk.main.device")"
ENCRYPTED="$(nix eval --json "${FLAKE}#nixosConfigurations.${HOST}.config.disko.devices.disk.main.content.partitions.ROOT.content.type" | jq -r '. == "luks"')"

echo "=================================================="
echo " MisguidedNix installer"
echo " Target host: ${HOST}"
echo " Flake URI:   ${FLAKE}"
echo " Disk:        ${DISK}"
echo " Encrypted:   ${ENCRYPTED}"
echo "=================================================="
echo ""
lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINTS "${DISK}" || {
  echo "Error: ${DISK} does not exist on this machine. Set the right device in hosts/${HOST}/disko.nix." >&2
  lsblk -d -o NAME,SIZE,MODEL
  exit 1
}
echo ""
echo "WARNING: This will repartition and FORMAT ${DISK} (hosts/${HOST}/disko.nix)."
echo "All existing data on that drive will be PERMANENTLY ERASED."
echo ""
read -r -p "Type the host name (${HOST}) to continue: " confirm
if [ "${confirm}" != "${HOST}" ]; then
  echo "Installation aborted."
  exit 0
fi

# 1. Partition, format and mount with Disko
echo "--> [1/3] Running Disko for ${HOST}..."
if [ "${ENCRYPTED}" = "true" ]; then
  echo "    You'll be asked for a LUKS passphrase. Keep it: it unlocks the disk"
  echo "    until you enroll the TPM after first boot."
fi
disko --mode destroy,format,mount --yes-wipe-all-disks --flake "${FLAKE}#${HOST}"

# 2. Install NixOS
# Without Midra's cache the bootstrap variant goes in (KDE Plasma instead of
# Denial): Denial's Flutter engine isn't in Denial's cache and can't be
# compiled on a live USB.
echo "--> [2/3] Installing NixOS (${TARGET})..."
nixos-install --flake "${FLAKE}#${TARGET}" --no-root-passwd

# 3. Copy this repo into the new system so you can rebuild from it
if [ -d "${FLAKE}" ]; then
  echo "--> [3/3] Copying the repo to /${DEST_REL}..."
  SRC="$(realpath "${FLAKE}")"
  mkdir -p "/mnt/${DEST_REL}"
  cp -a "${SRC}/." "/mnt/${DEST_REL}/"
  nixos-enter --root /mnt -c "chown -R ${USER_NAME}:users /home/${USER_NAME}/Projects"
else
  echo "--> [3/3] Flake '${FLAKE}' is not a local folder; after first boot run:"
  echo "    git clone https://github.com/MisguidedMercury/MisguidedNix ~/Projects/MisguidedNix"
fi

echo "=================================================="
echo " Done. Reboot and log in as ${USER_NAME} (password: the default; change it with passwd)."
if [ "${TARGET}" = "${HOST}" ]; then
  echo " Denial is installed. Pick it at the login screen."
else
echo " You'll land in KDE Plasma. Then build the full system with Denial (this"
echo " compiles Denial's Flutter engine: several hours, ~64 GiB of free space):"
echo "   update      (alias for nh os switch)"
echo " and choose Denial at the login screen after rebooting."
fi
if [ "${ENCRYPTED}" = "true" ]; then
  echo " Unlock with the TPM instead of the passphrase:"
  echo "   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/luks"
fi
echo " Then set up Denial development with: denial-setup"
echo "=================================================="
