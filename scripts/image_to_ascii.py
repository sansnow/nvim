#!/usr/bin/env python3
"""Convert a local image into KURO's static, terminal-aspect-correct ASCII headers.

Requires Pillow only while converting. Neovim reads the resulting text files.
"""
import argparse
from pathlib import Path

from PIL import Image, ImageChops

RAMP = " .:-=+*#%@"
SIZES = (
    ("dashboard.txt", 80, 26),
    ("dashboard-medium.txt", 64, 21),
    ("dashboard-compact.txt", 48, 16),
    ("dashboard-tiny.txt", 32, 10),
    ("dashboard-micro.txt", 20, 6),
)


def convert(image, width, height):
    values = list(image.resize((width, height), Image.Resampling.LANCZOS).tobytes())
    ordered = sorted(values)
    low, high = ordered[int(len(values) * 0.25)], ordered[int(len(values) * 0.98)]
    span = max(high - low, 1)
    characters = [
        RAMP[round(max(0, min(1, (value - low) / span)) ** 0.8 * (len(RAMP) - 1))]
        for value in values
    ]
    return "\n".join(
        "".join(characters[start : start + width]).rstrip()
        for start in range(0, len(characters), width)
    ) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("--output-dir", type=Path, default=Path(__file__).resolve().parents[1] / "assets")
    args = parser.parse_args()
    image = Image.open(args.image).convert("RGB")
    red, green, blue = image.split()
    # Equal treatment of bright pink and cyan preserves this image's ink density.
    ink = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    args.output_dir.mkdir(parents=True, exist_ok=True)
    for name, width, height in SIZES:
        path = args.output_dir / name
        path.write_text(convert(ink, width, height), encoding="ascii")
        print(f"{path}: {width} columns × {height} rows")


if __name__ == "__main__":
    main()
