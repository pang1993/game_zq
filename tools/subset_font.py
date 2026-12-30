"""Produce the web and Android font from the OFL Noto Sans SC variable TTF."""
from pathlib import Path
import sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root = Path(__file__).resolve().parents[1]
files = [root / f for f in ["main.gd", "canvas.gd", "project.godot"]]
for folder in ["gorge", "jingzhou", "skirmish", "art"]:
    files.extend((root / folder).rglob("*.gd"))
text = {ord(ch) for f in files for ch in f.read_text() if ch.isprintable()}
text.update(range(32, 127))
font = TTFont(sys.argv[1])
print("Characters",len(text),"unavailable", "".join(map(chr, sorted(text-set(font.getBestCmap())))))
job = subset.Subsetter()
job.populate(unicodes=text)
job.subset(font)
instantiateVariableFont(font, {"wght": 500}, inplace=True)
font.save(sys.argv[2])
