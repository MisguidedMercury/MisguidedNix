"""What differs between the two machines. Disks are in hosts/<Host>.conf."""

from dataclasses import dataclass, field

import decman

from misguided.hardware import IntelArc, NvidiaHybrid


@dataclass(frozen=True)
class Host:
    microcode: str
    kernel_params: str = ""
    initramfs_modules: str = ""
    modules: list[decman.Module] = field(default_factory=list)


HOSTS = {
    # Intel CPU + RTX 3050 Ti laptop
    "Midra": Host(
        microcode="intel-ucode",
        modules=[NvidiaHybrid()],
    ),
    # AMD CPU + Intel Arc B570
    "Malenia": Host(
        microcode="amd-ucode",
        initramfs_modules="xe",  # display comes up in the initramfs
        modules=[IntelArc()],
    ),
}
