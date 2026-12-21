# mango-palette IMAGE: print the 24 colors scripts/wallpaper-theme takes, one
# a line: bg, bg-alt, fg, border, primary, secondary, alert, disabled, then
# the 16 terminal colors. The 8 named colors are matugen's Material You
# scheme for the image (dark); the terminal colors are the usual eight hues,
# tinted toward the image's primary so they sit with the rest.
import colorsys
import json
import subprocess
import sys

MATUGEN = "@matugen@"


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def rgbhex(r, g, b):
    return "#%02x%02x%02x" % tuple(round(max(0, min(1, v)) * 255) for v in (r, g, b))


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: mango-palette IMAGE")
    out = subprocess.run(
        [MATUGEN, "image", sys.argv[1], "--json", "hex", "--dry-run",
         "--mode", "dark", "--prefer", "saturation"],
        capture_output=True, text=True, check=True).stdout
    data = json.loads(out[out.index("{"):])
    c = {k: v["dark"]["color"] for k, v in data["colors"].items()}

    named = [c["surface"], c["surface_container_high"], c["on_surface"],
             c["outline_variant"], c["primary"], c["secondary"], c["error"],
             c["outline"]]

    ph, _, ps = colorsys.rgb_to_hls(*hexrgb(c["primary"]))
    sat = min(0.6, max(0.4, ps))

    def hue(deg, light):
        h = deg / 360
        d = ((ph - h + 0.5) % 1) - 0.5  # shortest way round to the primary
        return rgbhex(*colorsys.hls_to_rgb((h + 0.2 * d) % 1, light, sat))

    # red, green, yellow, blue, magenta, cyan
    hues = [355, 130, 45, 215, 300, 185]
    normal = [hue(h, 0.68) for h in hues]
    bright = [hue(h, 0.77) for h in hues]
    ansi = [c["surface_container_high"], *normal, c["on_surface_variant"],
            c["outline"], *bright, c["on_surface"]]

    print("\n".join(named + ansi))


main()
