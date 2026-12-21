# Malenia's disk. `sudo nix run .#install -- Malenia` formats it; check the
# device with `lsblk` on the live ISO first and change it here if it differs.
import ../common/disko.nix {
  device = "/dev/nvme0n1";
  encrypt = false;
  swapSize = "8G";
}
