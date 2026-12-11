"""Make a two-column contact sheet from the matched game captures."""
import sys
from pathlib import Path

from PIL import Image


def main(root):
    pairs = (("1920x1080", "en"), ("1920x1080", "tr"), ("1280x720", "tr"))
    states = ("idle", "wave", "boss", "tower_tooltip")
    width, height = 960, 540
    sheet = Image.new("RGB", (width * 2, height * len(pairs) * len(states)))
    for index, (resolution, language) in enumerate(pairs):
        for row, state in enumerate(states):
            for column, phase in enumerate(("before", "after")):
                file = root / phase / resolution / language / f"{state}.png"
                with Image.open(file) as image:
                    if image.size != tuple(map(int, resolution.split("x"))):
                        raise ValueError(f"Unexpected capture size for {file}")
                    sheet.paste(image.resize((width, height), Image.Resampling.LANCZOS),
                                (column * width, (index * len(states) + row) * height))
    sheet.save(root / "HUD_BEFORE_AFTER.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
