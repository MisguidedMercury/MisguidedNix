# NVIDIA on Midra, updated for current drivers (620 series) and Wayland/Denial.
{ config, pkgs, ... }:

{
  nixpkgs.config.nvidia.acceptLicense = true;

  services.xserver.videoDrivers = [ "nvidia" ];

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

    # NVIDIA's open kernel modules are now the default and recommended driver
    # for Turing (RTX 20 / GTX 16) and newer, and the only one for Blackwell
    # (RTX 50). Set to false ONLY if this GPU is Pascal (GTX 10) or older.
    open = true;

    # Saves VRAM to disk on suspend so Wayland sessions survive sleep.
    powerManagement.enable = true;
    # Turns the dGPU off when idle; only useful with PRIME offload below.
    powerManagement.finegrained = false;

    nvidiaSettings = true;

    # VA-API video decode through nvidia-vaapi-driver (Firefox, mpv...).
    videoAcceleration = true;

    # If Midra is a laptop with an Intel iGPU too, uncomment and fill in the
    # bus IDs from `nix shell nixpkgs#pciutils -c lspci | grep -E 'VGA|3D'`
    # (e.g. 00:02.0 -> "PCI:0@0:2:0").
    # prime = {
    #   offload.enable = true;
    #   offload.enableOffloadCmd = true; # `nvidia-offload <app>`
    #   intelBusId = "PCI:0@0:2:0";
    #   nvidiaBusId = "PCI:1@0:0:0";
    # };
    # powerManagement.finegrained = true;
  };

  # Droidloom needs the nvidia-drm module and the NVIDIA Vulkan driver, which
  # the settings above provide; its NixOS module adds its dma-heap helper.
  boot.kernelParams = [ "nvidia-drm.fbdev=1" ];

  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    GBM_BACKEND = "nvidia-drm";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };

  environment.systemPackages = with pkgs; [
    nvtop
    vulkan-tools
  ];
}
