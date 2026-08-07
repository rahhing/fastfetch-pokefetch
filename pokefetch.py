#!/usr/bin/env python3
import colorsys
import os
import re
import subprocess
import sys
from collections import Counter

def clamp(val, low=0, high=255):
    return max(low, min(high, int(val)))

def find_fastfetch_binary():
    current_script = os.path.realpath(__file__)
    for path in ["/usr/bin/fastfetch", "/bin/fastfetch", "/usr/local/bin/fastfetch"]:
        if os.path.exists(path) and os.path.realpath(path) != current_script:
            return path
    try:
        proc = subprocess.run(["which", "-a", "fastfetch"], capture_output=True, text=True)
        for line in proc.stdout.splitlines():
            p = line.strip()
            if os.path.exists(p) and os.path.realpath(p) != current_script:
                return p
    except Exception:
        pass
    return "fastfetch"

def main():
    proc = subprocess.run(["pokemon-colorscripts", "-r", "--no-title"], capture_output=True, text=True)
    raw_sprite = proc.stdout
    fastfetch_bin = find_fastfetch_binary()

    if not raw_sprite:
        subprocess.run([fastfetch_bin] + sys.argv[1:])
        return

    lines = raw_sprite.splitlines()
    sprite = "\n".join(line + "\033[0m" for line in lines)

    matches = re.findall(r"(?:38|48);2;(\d+);(\d+);(\d+)", raw_sprite)

    color_counts = Counter()
    for r_str, g_str, b_str in matches:
        r, g, b = int(r_str), int(g_str), int(b_str)
        rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
        h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
        if v >= 0.4 and not (v > 0.9 and s < 0.15):
            qr = round(r / 16) * 16
            qg = round(g / 16) * 16
            qb = round(b / 16) * 16
            color_counts[(qr, qg, qb)] += 1

    if not color_counts:
        primary = (255, 200, 100)
        secondary = (100, 200, 255)
    else:
        def score(item):
            (r, g, b), count = item
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
            return count * (1.0 + 4.0 * s) * (v if v <= 0.85 else 1.6 - v)

        sorted_colors = sorted(color_counts.items(), key=score, reverse=True)
        primary = sorted_colors[0][0]

        secondary = primary
        p_h, p_s, p_v = colorsys.rgb_to_hsv(primary[0] / 255.0, primary[1] / 255.0, primary[2] / 255.0)
        for (r, g, b), count in sorted_colors[1:]:
            h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if abs(h - p_h) > 0.08 or abs(s - p_s) > 0.25:
                secondary = (r, g, b)
                break

    p_h, p_s, p_v = colorsys.rgb_to_hsv(primary[0] / 255.0, primary[1] / 255.0, primary[2] / 255.0)
    if p_v < 0.65:
        p_rf, p_gf, p_bf = colorsys.hsv_to_rgb(p_h, p_s, 0.75)
        primary = (clamp(p_rf * 255), clamp(p_gf * 255), clamp(p_bf * 255))

    s_h, s_s, s_v = colorsys.rgb_to_hsv(secondary[0] / 255.0, secondary[1] / 255.0, secondary[2] / 255.0)
    if s_v < 0.65:
        s_rf, s_gf, s_bf = colorsys.hsv_to_rgb(s_h, s_s, 0.75)
        secondary = (clamp(s_rf * 255), clamp(s_gf * 255), clamp(s_bf * 255))

    p_str = f"38;2;{primary[0]};{primary[1]};{primary[2]}"
    s_str = f"38;2;{secondary[0]};{secondary[1]};{secondary[2]}"

    cmd = [
        fastfetch_bin,
        "--logo-type", "data-raw",
        "--logo", sprite,
        "--color-keys", p_str,
        "--color-title", p_str,
        "--color-output", s_str,
        "--color-separator", p_str
    ] + sys.argv[1:]

    subprocess.run(cmd)

if __name__ == "__main__":
    main()
