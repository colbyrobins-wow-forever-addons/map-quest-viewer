"""Renders release/project-icon.png (512 x 512), the Map Quest Viewer logo.

Original artwork: a folded parchment map with a dotted route and a gold
location pin, and a small quest card with a checklist. Drawn at 4x and scaled
down for smooth edges. Needs Pillow. Run from the repository root:

    python assets/render-icon.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

S = 4                      # supersampling factor
N = 512 * S


def p(*xy):
    return [v * S for v in xy]


def radial_background():
    bg = Image.new("RGB", (N, N))
    px = bg.load()
    cx, cy = N * 0.5, N * 0.42
    inner, outer = (34, 70, 92), (6, 14, 22)
    rmax = math.hypot(N, N) * 0.55
    for y in range(0, N, S):
        for x in range(0, N, S):
            t = min(1.0, math.hypot(x - cx, y - cy) / rmax)
            c = tuple(int(inner[i] + (outer[i] - inner[i]) * t) for i in range(3))
            for dy in range(S):
                for dx in range(S):
                    px[x + dx, y + dy] = c
    return bg


def main():
    img = radial_background().convert("RGBA")

    # Soft shadow under the map.
    shadow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).polygon(p(78, 140, 200, 112, 318, 140, 440, 112, 450, 400, 328, 428, 210, 400, 88, 428),
                                   fill=(0, 0, 0, 150))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(14 * S)))

    d = ImageDraw.Draw(img)
    # Tri-fold parchment map: three panels, the middle one darker (the fold).
    panels = [
        (p(70, 128, 192, 100, 204, 388, 82, 416), (233, 214, 168)),
        (p(192, 100, 310, 128, 322, 416, 204, 388), (210, 186, 136)),
        (p(310, 128, 432, 100, 444, 388, 322, 416), (238, 220, 176)),
    ]
    for poly, color in panels:
        d.polygon(poly, fill=color, outline=(120, 88, 50), width=3 * S)

    # Coastline and a lake, in muted ink.
    ink = (128, 104, 70)
    d.line(p(96, 200, 130, 180, 170, 196, 200, 170, 236, 186, 270, 160, 300, 176), fill=ink, width=4 * S, joint="curve")
    d.ellipse(p(340, 300, 410, 344), outline=ink, width=4 * S)

    # Dotted route toward the pin.
    route = [(120, 360), (160, 330), (205, 318), (250, 300), (285, 268), (305, 236)]
    for x, y in route:
        d.ellipse(p(x - 6, y - 6, x + 6, y + 6), fill=(160, 40, 34))

    # Gold location pin.
    cx, cy = 316, 196
    d.ellipse(p(cx - 46, cy - 70, cx + 46, cy + 22), fill=(242, 190, 60), outline=(120, 76, 14), width=4 * S)
    d.polygon(p(cx - 38, cy - 8, cx + 38, cy - 8, cx, cy + 62), fill=(242, 190, 60))
    d.line(p(cx - 38, cy - 8, cx, cy + 62, cx + 38, cy - 8), fill=(120, 76, 14), width=4 * S)
    d.ellipse(p(cx - 18, cy - 42, cx + 18, cy - 6), fill=(255, 246, 214), outline=(120, 76, 14), width=3 * S)

    # The quest card, bottom right, with a checklist.
    card = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    cd = ImageDraw.Draw(card)
    cd.rounded_rectangle(p(300, 300, 470, 470), radius=16 * S, fill=(0, 0, 0, 140))
    card = card.filter(ImageFilter.GaussianBlur(8 * S))
    img.alpha_composite(card)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(p(292, 290, 462, 460), radius=16 * S, fill=(18, 22, 34), outline=(230, 190, 102), width=5 * S)
    d.rounded_rectangle(p(312, 310, 442, 328), radius=6 * S, fill=(230, 190, 102))
    rows = [(352, True), (386, True), (420, False)]
    for y, done in rows:
        box = (90, 220, 110) if done else (200, 200, 210)
        d.rounded_rectangle(p(314, y - 11, 336, y + 11), radius=4 * S, outline=box, width=4 * S)
        if done:
            d.line(p(318, y, 324, y + 7, 334, y - 7), fill=(120, 240, 130), width=5 * S, joint="curve")
        d.rounded_rectangle(p(346, y - 5, 440 if done else 420, y + 5), radius=5 * S,
                            fill=(120, 240, 130) if done else (225, 225, 235))

    out = os.path.join("release", "project-icon.png")
    img.resize((512, 512), Image.LANCZOS).convert("RGB").save(out, optimize=True)
    print("wrote", out)


if __name__ == "__main__":
    main()
