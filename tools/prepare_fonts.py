"""Stage the unmodified Simplified Chinese face and supporting Noto fonts in CI."""
from pathlib import Path
from shutil import copyfile
from fontTools.ttLib import TTCollection, TTFont

root = Path('/usr/share/fonts')
out = Path('fonts')
out.mkdir(exist_ok=True)
collection = TTCollection(next(root.rglob("NotoSansCJK-Regular.ttc")))
face = next(item for item in collection.fonts
            if item["name"].getDebugName(6) == "NotoSansCJKsc-Regular")
face.save(out / "Chinese.otf")
copyfile(next(root.rglob("NotoSansThai-Regular.ttf")), out / "Thai.ttf")
copyfile(next(root.rglob("NotoSansSymbols2-Regular.ttf")), out / "Symbols.ttf")
for pkg in ("fonts-noto-cjk", "fonts-noto-core"):
    copyfile(Path("/usr/share/doc") / pkg / "copyright", out / (pkg + ".txt"))
coverage = set()
for path in list(out.glob("*.otf")) + list(out.glob("*.ttf")):
    with TTFont(path) as font:
        coverage.update(font.getBestCmap())
for ch in "地下印钞工厂青轮红匣阿猜฿":
    if ord(ch) not in coverage:
        raise ValueError("Missing glyph " + ch)
print("Bundled Noto and verified essential glyphs.")
