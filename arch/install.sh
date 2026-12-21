#!/usr/bin/env bash
# Installs Arch on one of the machines, ready for bootstrap.sh.
#
# From the Arch ISO (booted in UEFI mode, connected to the network):
#   pacman -Sy git && git clone https://github.com/MisguidedMercury/MisguidedNix
#   MisguidedNix/arch/install.sh Malenia
#
# ERASES the disk named in hosts/<Host>.conf.
set -euo pipefail

ARCH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_NAME=mercury
HOST="${1:-}"
MOUNT_OPTIONS=noatime,compress=zstd

# Subvolumes besides @. Everything here stays as it is when @ is rolled back:
# your files, logs, downloaded packages and Android's storage.
SUBVOLUMES=(
  @home:/home
  @snapshots:/.snapshots
  @log:/var/log
  @pkg:/var/cache/pacman/pkg
  @droidloom:/var/lib/droidloom
  @swap:/swap
)

# Keep in step with misguided/: decman removes packages it doesn't know.
PACKAGES=(
  base base-devel linux linux-firmware btrfs-progs dosfstools
  grub efibootmgr mkinitcpio grub-btrfs networkmanager git zsh nano
)

die() {
  echo "install.sh: $*" >&2
  exit 1
}

partition() { # /dev/sda 1 -> /dev/sda1, /dev/nvme0n1 1 -> /dev/nvme0n1p1
  if [[ "$1" =~ [0-9]$ ]]; then echo "$1p$2"; else echo "$1$2"; fi
}

create_disk() { # <disk>: partitions and formats it, and mounts it on /mnt
  local disk="$1" esp root entry
  esp="$(partition "$disk" 1)"
  root="$(partition "$disk" 2)"

  wipefs --all "$disk"
  sfdisk "$disk" <<'LAYOUT'
label: gpt
size=1GiB, type=uefi, name=boot
type=linux, name=root
LAYOUT
  udevadm settle

  mkfs.fat -F 32 -n BOOT "$esp"
  mkfs.btrfs -f -L arch "$root"

  mount "$root" /mnt
  btrfs subvolume create /mnt/@
  for entry in "${SUBVOLUMES[@]}"; do
    btrfs subvolume create "/mnt/${entry%%:*}"
  done
  umount /mnt

  mount -o "$MOUNT_OPTIONS,subvol=@" "$root" /mnt
  for entry in "${SUBVOLUMES[@]}"; do
    mount --mkdir -o "$MOUNT_OPTIONS,subvol=${entry%%:*}" "$root" "/mnt${entry#*:}"
  done
  chmod 750 /mnt/.snapshots
  mount --mkdir -o umask=0077 "$esp" /mnt/efi
  btrfs filesystem mkswapfile --size "$SWAP_SIZE" /mnt/swap/swapfile
}

write_fstab() { # <disk>. No subvolid=, which would break after a rollback.
  local disk="$1" esp_id root_id entry
  esp_id="$(blkid -s UUID -o value "$(partition "$disk" 1)")"
  root_id="$(blkid -s UUID -o value "$(partition "$disk" 2)")"
  {
    echo "UUID=$root_id / btrfs $MOUNT_OPTIONS,subvol=/@ 0 0"
    for entry in "${SUBVOLUMES[@]}"; do
      echo "UUID=$root_id ${entry#*:} btrfs $MOUNT_OPTIONS,subvol=/${entry%%:*} 0 0"
    done
    echo "UUID=$esp_id /efi vfat umask=0077 0 2"
    echo "/swap/swapfile none swap defaults 0 0"
  } > /mnt/etc/fstab
}

main() {
  [[ -f "$ARCH_DIR/hosts/$HOST.conf" ]] || die "usage: install.sh Midra|Malenia"
  [[ "$(id -u)" -eq 0 ]] || die "run this as root"
  [[ -d /sys/firmware/efi ]] || die "the ISO was not booted in UEFI mode"
  command -v pacstrap > /dev/null || die "run this from the Arch ISO"
  # shellcheck source=/dev/null
  source "$ARCH_DIR/hosts/$HOST.conf"
  [[ -b "$DISK" ]] || die "$DISK does not exist here; set the disk in hosts/$HOST.conf"

  lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINTS "$DISK"
  echo
  echo "This ERASES $DISK and installs Arch as $HOST."
  read -r -p "Type the host name ($HOST) to continue: " answer
  [[ "$answer" == "$HOST" ]] || die "cancelled"

  echo "==> Preparing $DISK"
  create_disk "$DISK"

  echo "==> Installing Arch"
  case "$HOST" in
    Midra) PACKAGES+=(intel-ucode) ;;
    Malenia) PACKAGES+=(amd-ucode) ;;
  esac
  cp "$ARCH_DIR/files/etc/pacman.d/mirrorlist" /etc/pacman.d/mirrorlist # pacstrap copies it
  pacstrap -K /mnt "${PACKAGES[@]}"
  write_fstab "$DISK"

  echo "==> Configuring"
  echo "$HOST" > /mnt/etc/hostname
  cp "$ARCH_DIR"/files/etc/{locale.gen,locale.conf,vconsole.conf} /mnt/etc/
  install -m 440 "$ARCH_DIR/files/etc/sudoers.d/10-wheel" /mnt/etc/sudoers.d/10-wheel
  ln -sf /usr/share/zoneinfo/America/Chicago /mnt/etc/localtime
  arch-chroot /mnt hwclock --systohc
  arch-chroot /mnt locale-gen
  arch-chroot /mnt systemctl enable NetworkManager.service
  arch-chroot /mnt grub-install --target=x86_64-efi --efi-directory=/efi --boot-directory=/efi --bootloader-id=Arch
  arch-chroot /mnt grub-mkconfig -o /efi/grub/grub.cfg

  arch-chroot /mnt useradd --create-home --groups wheel --shell /usr/bin/zsh "$USER_NAME"
  touch "/mnt/home/$USER_NAME/.zshrc" # skips zsh's first-run questions
  mkdir -p "/mnt/home/$USER_NAME/Projects"
  cp -a "$(dirname "$ARCH_DIR")" "/mnt/home/$USER_NAME/Projects/MisguidedNix"
  arch-chroot /mnt chown -R "$USER_NAME:$USER_NAME" "/home/$USER_NAME"

  echo "==> Choose a password for $USER_NAME"
  until arch-chroot /mnt passwd "$USER_NAME"; do :; done

  cat <<DONE

Done. Reboot, log in as $USER_NAME (on Wi-Fi, connect with \`nmtui\`), then run:
  ~/Projects/MisguidedNix/arch/bootstrap.sh
DONE
}

# Lets the disk functions be sourced and tested on their own.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main; fi
