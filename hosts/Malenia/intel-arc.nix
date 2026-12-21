# Intel Arc B570 (Battlemage) on Malenia. Battlemage only runs on the `xe`
# kernel driver, which kernel 7.3 binds to it by default.
{ pkgs, ... }:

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

  # Load xe early so the display comes up in the initrd.
  boot.initrd.kernelModules = [ "xe" ];

  # `intel_gpu_top` without root.
  hardware.intel-gpu-tools.enable = true;

  environment.systemPackages = with pkgs; [
    nvtop
    vulkan-tools
    libva-utils
  ];
}
