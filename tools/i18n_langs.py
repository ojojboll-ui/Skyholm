"""Fold the translations in i18n/langs/<locale>.txt into i18n/strings.csv.

Each file has one line per line of i18n/source_en.txt, in the same order
(\\n for a line break). Run after tools/i18n_extract.py:

    python -I tools/i18n_langs.py

A line that is still English in source_en.txt but missing in a language
falls back to English in the game.
"""
import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(sys.argv[0]))
ROOT = os.path.dirname(HERE)
I18N = os.path.join(ROOT, "i18n")
TABLE = os.path.join(I18N, "strings.csv")
# the order the languages are listed in the settings
LANGS = ["de", "fr", "es", "pt_BR", "it", "pl", "ru", "tr", "ja", "ko", "zh_CN", "zh_TW"]


def lines(path):
    with open(path, encoding="utf-8") as f:
        return [l.rstrip("\r\n").replace("\\n", "\n") for l in f.read().split("\n")]


def edge(src, text):
    """Keep the spaces a fragment had in English: it is glued to others."""
    lead = src[: len(src) - len(src.lstrip(" "))]
    tail = src[len(src.rstrip(" ")):]
    return lead + text.strip(" ") + tail


if __name__ == "__main__":
    src = lines(os.path.join(I18N, "source_en.txt"))
    while src and src[-1] == "":
        src.pop()
    rows = list(csv.DictReader(open(TABLE, encoding="utf-8")))
    for code in LANGS:
        got = lines(os.path.join(I18N, "langs", code + ".txt"))[: len(src)]
        if len(got) < len(src):
            sys.exit("%s.txt has %d lines, source_en.txt %d" % (code, len(got), len(src)))
        by_en = {s: edge(s, t) for s, t in zip(src, got)}
        for r in rows:
            r[code] = by_en.get(r["en"], r["en"])
    with open(TABLE, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["keys", "sv", "en"] + LANGS)
        w.writeheader()
        w.writerows(rows)
    print("%d lines, %d languages" % (len(rows), len(LANGS) + 2))
