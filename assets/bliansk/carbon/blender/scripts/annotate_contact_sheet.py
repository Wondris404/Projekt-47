#!/usr/bin/env python3
"""
Popíše vyrenderovaný kontaktný hárok 38 unikátnych modelov Błiańska (ID, názov, rozmery v m, počet trojuholníkov)
do finálneho súboru carbon_bliansk_test/blender/renders/01_katalog_kontaktny_harok.png.
"""

import os
import json
from PIL import Image, ImageDraw, ImageFont

BASE = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FONTS_DIR = os.path.abspath(os.path.join(BASE, "..", "ui", "fonts"))
MANIFEST_PATH = os.path.join(BASE, "catalog_manifest.json")
RAW_IMG = os.path.join(BASE, "renders", "01_katalog_kontaktny_harok_raw.png")
OUT_IMG = os.path.join(BASE, "renders", "01_katalog_kontaktny_harok.png")


def main():
    with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    img = Image.open(RAW_IMG).convert("RGBA")
    W, H = img.size

    # Pridáme čistú hlavičkovú lištu hore (76 px)
    canvas = Image.new("RGBA", (W, H + 76), (15, 17, 21, 255))
    canvas.paste(img, (0, 76))
    draw = ImageDraw.Draw(canvas, "RGBA")

    f_head = ImageFont.truetype(os.path.join(FONTS_DIR, "BarlowCondensed-Bold.ttf"), 30)
    f_sub = ImageFont.truetype(os.path.join(FONTS_DIR, "JetBrainsMono.ttf"), 15)
    f_code = ImageFont.truetype(os.path.join(FONTS_DIR, "JetBrainsMono.ttf"), 9)
    f_name = ImageFont.truetype(os.path.join(FONTS_DIR, "NotoSans.ttf"), 10)

    # Hlavička
    draw.rectangle([0, 0, W, 74], fill=(17, 19, 24, 255))
    draw.line([(0, 74), (W, 74)], fill=(212, 137, 66, 255), width=2)
    draw.text((24, 12), "PROJEKT-47 // BŁIAŃSK — KATALÓG UNIKÁTNYCH 3D MODELOV (BLENDER 5.3.1 · CYCLES AgX)", fill=(236, 229, 216, 255), font=f_head)
    summary = (
        f"Unikátne modely: {manifest['unique_assets_count']} ks  |  "
        f"Spolu trojuholníky katalógu: {manifest['total_unique_tris']} tri  |  "
        f"Mierka: 1 jednotka = 1,00 m  |  Pivot: Z=0,000, Scale=(1,1,1)  |  glTF PBR (BC + ORM + Normal +Y)"
    )
    draw.text((24, 47), summary, fill=(212, 137, 66, 255), font=f_sub)

    # Kartičky pod každým z 38 modelov
    for item in manifest["assets"]:
        px, py = item["label_px"]
        py += 76
        bw, bh = 236, 46
        x0 = max(8, min(W - bw - 8, int(px - bw * 0.5)))
        y0 = max(82, min(H + 76 - bh - 6, int(py - 8)))

        draw.rectangle([x0, y0, x0 + bw, y0 + bh], fill=(14, 17, 21, 228), outline=(107, 68, 60, 220), width=1)
        draw.rectangle([x0, y0, x0 + 4, y0 + bh], fill=(212, 137, 66, 255))

        d = item["dims_m"]
        line1 = f"{item['code']} · {d[0]:.2f}×{d[1]:.2f}×{d[2]:.2f}m · {item['tris']} tri"
        title = item["title"]
        if len(title) > 33:
            title = title[:32] + "…"

        draw.text((x0 + 9, y0 + 5), line1, fill=(212, 137, 66, 255), font=f_code)
        draw.text((x0 + 9, y0 + 24), title, fill=(232, 226, 214, 255), font=f_name)

    canvas.convert("RGB").save(OUT_IMG, "PNG", optimize=True)
    if os.path.exists(RAW_IMG):
        os.remove(RAW_IMG)
    print(f"Saved annotated contact sheet: {OUT_IMG}")


if __name__ == "__main__":
    main()
