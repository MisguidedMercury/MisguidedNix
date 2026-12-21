import decman
from decman import File
from decman.plugins import pacman, systemd

# Both machines draw the desktop on an Intel GPU.
INTEL_GRAPHICS = {
    "mesa",
    "lib32-mesa",
    "vulkan-intel",
    "lib32-vulkan-intel",
    "intel-media-driver",  # VA-API (iHD)
    "vpl-gpu-rt",  # Quick Sync
    "libva-utils",
    "vulkan-tools",
    "nvtop",
}


class IntelArc(decman.Module):
    """Malenia: Arc B570 (Battlemage) on the xe driver."""

    def __init__(self):
        super().__init__("intel-arc")

    @pacman.packages
    def packages(self) -> set[str]:
        return INTEL_GRAPHICS | {
            "intel-compute-runtime",  # OpenCL + Level Zero
            "intel-gpu-tools",
        }


class NvidiaHybrid(decman.Module):
    """Midra: Intel iGPU for the desktop, RTX 3050 Ti on demand (`nvidia-offload <app>`)."""

    def __init__(self):
        super().__init__("nvidia-hybrid")

    @pacman.packages
    def packages(self) -> set[str]:
        return INTEL_GRAPHICS | {
            "nvidia-open",
            "nvidia-utils",
            "lib32-nvidia-utils",
            "nvidia-settings",
            "nvidia-prime",  # prime-run
            "libva-nvidia-driver",
        }

    @systemd.units
    def units(self) -> set[str]:
        return {
            "nvidia-powerd.service",  # Dynamic Boost
            "nvidia-suspend.service",
            "nvidia-hibernate.service",
            "nvidia-resume.service",
        }

    def files(self) -> dict[str, File]:
        return {
            "/etc/modprobe.d/nvidia.conf": File(source_file="./files/etc/modprobe.d/nvidia.conf"),
            "/etc/udev/rules.d/80-nvidia-pm.rules": File(
                source_file="./files/etc/udev/rules.d/80-nvidia-pm.rules"
            ),
        }

    def symlinks(self) -> dict[str, str]:
        # Same command as on NixOS, so Steam launch options keep working.
        return {"/usr/local/bin/nvidia-offload": "/usr/bin/prime-run"}

    def on_change(self, store):
        decman.prg(["mkinitcpio", "-P"])  # modprobe.d is copied into the initramfs
