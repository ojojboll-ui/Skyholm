"""Cut the Noto Serif fonts (downloaded from github.com/google/fonts, ofl/)
to regular weight and the letters in i18n/strings.csv: python -I
tools/subset_fonts.py <folder with the downloads> <project folder>."""
import csv, sys
from fontTools.ttLib import TTFont
from fontTools import subset
from fontTools.varLib import instancer
D, P = sys.argv[1], sys.argv[2]
rows = list(csv.DictReader(open(P + "/i18n/strings.csv", encoding="utf-8")))
lang = __import__("re").findall
names = "English Svenska Deutsch Français Español Português (Brasil) Italiano Polski Русский Türkçe 日本語 한국어 简体中文 繁體中文"
def chars(cols):
    s = set(names)
    for r in rows:
        for c in cols:
            s |= set(r[c])
    return "".join(sorted(ch for ch in s if ord(ch) > 32))
jobs = {"NotoSerif": ["ru"], "NotoSerifJP": ["ja"], "NotoSerifKR": ["ko"], "NotoSerifSC": ["zh_CN"], "NotoSerifTC": ["zh_TW"]}
for name, cols in jobs.items():
    f = TTFont(D + "/" + name)
    axes = {a.axisTag: (400 if a.axisTag == "wght" else 100) for a in f["fvar"].axes}
    f = instancer.instantiateVariableFont(f, axes)
    opt = subset.Options(); opt.layout_features = ["*"]; opt.name_IDs = ["*"]
    s = subset.Subsetter(opt); s.populate(text=chars(cols)); s.subset(f)
    out = P + "/fonts/" + name + "-Skyholm.ttf"
    f.save(out); print(out, len(chars(cols)))
