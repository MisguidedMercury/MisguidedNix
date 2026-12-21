# Disk layout shared by Midra and Malenia. Each host's disko.nix calls this:
#
#   import ../common/disko.nix { device = "/dev/nvme0n1"; encrypt = false; }
#
# GPT: 1 GiB EFI system partition + the rest as Btrfs (LUKS only if encrypt = true)
# with subvolumes @, @home, @nix and @swap.
#
# Encrypted installs ask for a LUKS passphrase while formatting. After the
# first boot, enroll the TPM so the disk unlocks by itself (the passphrase
# stays as a fallback):
#
#   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/luks
#
# Changing `encrypt` or `device` on an installed machine means reinstalling
# (`sudo nix run .#install -- <Host>` wipes the disk).
{
  device,
  encrypt ? false,
  swapSize ? "8G",
}:
{ lib, ... }:
let
  btrfs = {
    type = "btrfs";
    extraArgs = [
      "-L"
      "Nixos-root"
      "-f"
    ];
    subvolumes = {
      "@" = {
        mountpoint = "/";
        mountOptions = [
          "noatime"
          "compress=zstd"
        ];
      };
      "@home" = {
        mountpoint = "/home";
        mountOptions = [
          "noatime"
          "compress=zstd"
          "nodev"
          "nosuid"
        ];
      };
      "@nix" = {
        mountpoint = "/nix";
        mountOptions = [
          "noatime"
          "compress=zstd"
          "nodev"
          "nosuid"
        ];
      };
      "@swap" = {
        mountpoint = "/swap";
        mountOptions = [
          "noatime"
          "nodatacow"
        ];
        swap.swapfile.size = swapSize;
      };
    };
  };
in
{
  disko.devices.disk.main = {
    device = lib.mkDefault device;
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          label = "boot";
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
            extraArgs = [
              "-n"
              "Nixos-boot"
            ];
          };
        };
        ROOT = {
          label = if encrypt then "luks" else "root";
          size = "100%";
          content =
            if encrypt then
              {
                type = "luks";
                name = "cryptroot";
                settings = {
                  allowDiscards = true;
                  crypttabExtraOpts = [ "tpm2-device=auto" ]; # TPM unlock, passphrase as fallback
                };
                content = btrfs;
              }
            else
              btrfs;
        };
      };
    };
  };

  # The (systemd) initrd reads `tpm2-device=auto` and unlocks with the TPM.
  boot.initrd.systemd.tpm2.enable = lib.mkIf encrypt true;
  security.tpm2.enable = lib.mkIf encrypt true;
}
