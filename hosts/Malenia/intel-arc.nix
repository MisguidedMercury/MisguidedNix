# Intel Arc on Malenia, updated for current kernels (7.3) and Mesa.
{ pkgs, lib, ... }:

let
  # Alchemist (A380/A580/A750/A770) works on either driver; i915 is the
  # kernel's default for it. Battlemage (B570/B580) and newer only run on
  # `xe`. Set this to "xe" on Battlemage, or to try xe on Alchemist.
  driver = "i915";
  # PCI device ID for forcing xe on Alchemist: `lspci -nn | grep -i vga`,
  # the 4 hex digits after 8086: (e.g. 56a0 for an A770).
  deviceId = "";
in
{
  services.xserver.videoDrivers = [ "modesetting" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver # VA-API (iHD)
      vpl-gpu-rt # Quick Sync / oneVPL video encode
      intel-compute-runtime # OpenCL + Level Zero
    ];
    extraPackages32 = with pkgs.driversi686Linux; [ intel-media-driver ];
  };

  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  boot.initrd.kernelModules = [ driver ];

  # GuC/HuC submission is already the default on Arc, so the old
  # `i915.enable_guc=3` flag is gone.
  boot.kernelParams = lib.optionals (driver == "xe" && deviceId != "") [
    "i915.force_probe=!${deviceId}"
    "xe.force_probe=${deviceId}"
  ];

  # `intel_gpu_top` without root.
  hardware.intel-gpu-tools.enable = true;

  environment.systemPackages = with pkgs; [
    nvtop
    vulkan-tools
    libva-utils
  ];
}
