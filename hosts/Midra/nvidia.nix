# Midra: Intel iGPU + NVIDIA RTX 3050 Ti Laptop GPU (PRIME offload), driver 620.
{ config, pkgs, ... }:

{
  nixpkgs.config.nvidia.acceptLicense = true;

  # "modesetting" first keeps the Intel iGPU as the primary display GPU.
  services.xserver.videoDrivers = [
    "modesetting"
    "nvidia"
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # Steam / Proton
  };

  hardware.nvidia = {
    # Newest driver branch in nixpkgs (stable/production currently point at
    # the same 620.x; `beta` lags behind it).
    package = config.boot.kernelPackages.nvidiaPackages.latest;

    # Required for any Wayland compositor, Denial included.
    modesetting.enable = true;

    # RTX 3050 Ti Laptop (Ampere): NVIDIA's open kernel modules are the
    # recommended driver for Turing and newer.
    open = true;

    # Saves VRAM on suspend so Wayland sessions survive sleep.
    powerManagement.enable = true;
    # Powers the 3050 Ti off when nothing is using it (Ampere + PRIME offload).
    powerManagement.finegrained = true;

    # Lets the GPU borrow power from the CPU under load (supported on most
    # RTX 30 laptops; harmless if the firmware doesn't offer it).
    dynamicBoost.enable = true;

    nvidiaSettings = true;

    # VA-API video decode through nvidia-vaapi-driver (Firefox, mpv...).
    videoAcceleration = true;

    # Hybrid laptop: the Intel iGPU drives the desktop, the 3050 Ti wakes up
    # for games and apps you launch with `nvidia-offload <app>` (in Steam:
    # `nvidia-offload %command%`).
    # These bus IDs are the usual ones on Intel + RTX 30 laptops. Check them
    # with `nix shell nixpkgs#pciutils -c lspci | grep -E 'VGA|3D'`:
    # 00:02.0 -> "PCI:0@0:2:0", 01:00.0 -> "PCI:1@0:0:0".
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      intelBusId = "PCI:0@0:2:0";
      nvidiaBusId = "PCI:1@0:0:0";
    };
  };

  # Intel iGPU video decode for the desktop side.
  hardware.graphics.extraPackages = with pkgs; [
    intel-media-driver
    vpl-gpu-rt
  ];

  # Droidloom needs the nvidia-drm module and the NVIDIA Vulkan driver, which
  # the settings above provide; its NixOS module adds its dma-heap helper.
  boot.kernelParams = [ "nvidia-drm.fbdev=1" ];

  # The session runs on the Intel iGPU, so no global GBM/GLX overrides here.
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  environment.systemPackages = with pkgs; [
    nvtop
    vulkan-tools
  ];
}
