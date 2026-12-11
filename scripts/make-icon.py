# Draws the Uproot icon as an Icon Composer document: a small sprout above the ground line and the
# much larger root system below it. The roots are generated so they taper like real ones.
# Usage: python3 scripts/make-icon.py Uproot/Resources/AppIcon.icon [variant]
import json, math, os, sys

HORIZON = 440          # the ground line, on a 1024 canvas
CENTER = 512

VARIANTS = {
    # sky colour (Icon Composer turns it into a gradient), ground top/bottom, sprout top/bottom, roots
    "green": dict(sky="0.20,0.74,0.44", ground=("#0F4A36", "#06231A"), sprout=("#FFFFFF", "#DFF7E8"), roots="#F2FBF5", vein="#1C8F55"),
    "light": dict(sky="0.93,0.98,0.94", ground=("#22A75F", "#0A5535"), sprout=("#3CCB7B", "#1E9E59"), roots="#FFFFFF", vein="#0E6B3C"),
    "earth": dict(sky="0.22,0.72,0.44", ground=("#4C3626", "#22160F"), sprout=("#FFFFFF", "#E4F7EA"), roots="#F7ECDA", vein="#1C8F55"),
}

def point(c, t):
    u = 1 - t
    return tuple(u**3 * c[0][i] + 3 * u * u * t * c[1][i] + 3 * u * t * t * c[2][i] + t**3 * c[3][i] for i in (0, 1))

def tangent(c, t):
    u = 1 - t
    return tuple(3 * u * u * (c[1][i] - c[0][i]) + 6 * u * t * (c[2][i] - c[1][i]) + 3 * t * t * (c[3][i] - c[2][i]) for i in (0, 1))

def tapered(c, w0, w1, steps=40):
    """A filled shape along curve c that narrows from width w0 to w1, with a rounded tip."""
    left, right = [], []
    for i in range(steps + 1):
        t = i / steps
        (x, y), (dx, dy) = point(c, t), tangent(c, t)
        length = math.hypot(dx, dy) or 1
        half = (w0 + (w1 - w0) * t) / 2
        nx, ny = -dy / length * half, dx / length * half
        left.append((x + nx, y + ny)); right.append((x - nx, y - ny))
    path = "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in left + right[::-1]) + " Z"
    tip = point(c, 1)
    return f'<path d="{path}"/><circle cx="{tip[0]:.1f}" cy="{tip[1]:.1f}" r="{w1 / 2:.1f}"/>'

def curve(start, end, bend_start, bend_end):
    return [start, (start[0] + bend_start[0], start[1] + bend_start[1]), (end[0] + bend_end[0], end[1] + bend_end[1]), end]

def sweep(start, dx, dy):
    """A root that first follows its parent downwards, then sweeps outwards and flattens."""
    end = (start[0] + dx, start[1] + dy)
    return [start, (start[0] + dx * 0.14, start[1] + dy * 0.55), (end[0] - dx * 0.44, end[1] - dy * 0.06), end]

def roots():
    shapes = [tapered([(CENTER, HORIZON - 6), (507, 590), (517, 740), (CENTER, 886)], 54, 8)]
    # (depth on the taproot, how far out, how far down, width at the base): wide near the surface, narrower deeper.
    laterals = [(468, 330, 148, 34), (562, 262, 202, 28), (672, 152, 180, 22)]
    side_roots = [[(0.50, 58, 96), (0.78, 44, 84)], [(0.52, 40, 92), (0.80, 46, 62)], [(0.56, 30, 62)]]
    for side in (1, -1):
        for (y, reach, drop, width), children in zip(laterals, side_roots):
            y, reach = (y + 14, reach * 0.94) if side < 0 else (y, reach)   # the two sides are not mirror images
            main = sweep((CENTER, y), side * reach, drop)
            shapes.append(tapered(main, width, 6))
            for t, dx, dy in children:
                start = point(main, t)
                end = (start[0] + side * dx, start[1] + dy)
                # Side roots run straighter than the roots they grow from.
                shapes.append(tapered([start, (start[0] + side * dx * 0.30, start[1] + dy * 0.45),
                                       (end[0] - side * dx * 0.30, end[1] - dy * 0.25), end], width * 0.5, 4))
    return "".join(shapes)

def svg(body, defs=""):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>{defs}</defs>{body}</svg>\n'

def gradient(name, top, bottom):
    return (f'<linearGradient id="{name}" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>')

def build(folder, variant):
    v = VARIANTS[variant]
    os.makedirs(os.path.join(folder, "Assets"), exist_ok=True)
    stem = tapered([(CENTER, HORIZON + 6), (510, 400), (514, 366), (CENTER, 330)], 52, 36)
    grow = 'transform="translate(512 336) scale(1.16) translate(-512 -336)"'   # leaves drawn small, shown larger
    sprout = (f'<g fill="url(#leaf)">{stem}<g {grow}>'
              '<path d="M512 336 C 468 346, 352 330, 304 214 C 396 182, 502 230, 512 336 Z"/>'
              '<path d="M512 336 C 544 250, 640 164, 756 172 C 750 290, 642 362, 512 336 Z"/></g></g>'
              f'<g {grow} fill="none" stroke="{v["vein"]}" stroke-opacity="0.26" stroke-width="7" stroke-linecap="round">'
              '<path d="M498 320 Q 420 298 338 232"/><path d="M528 318 Q 622 278 724 192"/></g>')
    ground = (f'<rect x="0" y="{HORIZON}" width="1024" height="{1024 - HORIZON}" fill="url(#soil)"/>'
              f'<rect x="0" y="{HORIZON}" width="1024" height="9" fill="#FFFFFF" fill-opacity="0.16"/>')
    files = {
        "sprout.svg": svg(sprout, gradient("leaf", *v["sprout"])),
        "roots.svg": svg(f'<g fill="{v["roots"]}">{roots()}</g>'),
        "ground.svg": svg(ground, gradient("soil", *v["ground"])),
    }
    for name, text in files.items():
        open(os.path.join(folder, "Assets", name), "w").write(text)

    def group(image, shadow, glass=True):
        return {"layers": [{"image-name": image, "name": image[:-4], "glass": glass}],
                "shadow": {"kind": "neutral", "opacity": shadow},
                "translucency": {"enabled": False, "value": 0.5}}
    document = {
        "fill": {"automatic-gradient": f"srgb:{v['sky']},1.00000"},
        "groups": [group("sprout.svg", 0.5), group("roots.svg", 0.35), group("ground.svg", 0.3)],
        "supported-platforms": {"squares": ["macOS"]},
    }
    json.dump(document, open(os.path.join(folder, "icon.json"), "w"), indent=2)

if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "green")
