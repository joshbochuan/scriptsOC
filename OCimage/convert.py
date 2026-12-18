#!/usr/bin/env python3
import sys
from pathlib import Path
from PIL import Image


def center_crop_16_10(img: Image.Image) -> Image.Image:
    w, h = img.size
    if w * 10 > h * 16:          # too wide -> crop width
        new_w = h * 16 // 10
        left = (w - new_w) // 2
        return img.crop((left, 0, left + new_w, h))
    else:                        # too tall -> crop height
        new_h = w * 10 // 16
        top = (h - new_h) // 2
        return img.crop((0, top, w, top + new_h))


def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <input_image>")
        sys.exit(1)

    src = Path(sys.argv[1])
    img = Image.open(src)

    # Discard alpha (keeps the raw RGB values, drops the alpha channel)
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    img = img.convert("RGB")

    # Crop to 16:10 (center crop)
    img = center_crop_16_10(img)

    # Scale to 160x50, then to 160x100
    img = img.resize((160, 50), Image.LANCZOS)

    # Output 1: preview image
    preview_path = src.with_name(f"{src.stem}_preview.png")
    img.save(preview_path)

    # Output 2: text file of #RRGGBB values
    txt_path = src.with_name(f"{src.stem}_txt.txt")
    px = img.load()
    lines = []
    for y in range(50):
        lines.append("".join("#%02X%02X%02X" % px[x, y] for x in range(160)))
    txt_path.write_text("\n".join(lines) + "\n")

    print(f"Wrote {preview_path}")
    print(f"Wrote {txt_path}")


if __name__ == "__main__":
    main()