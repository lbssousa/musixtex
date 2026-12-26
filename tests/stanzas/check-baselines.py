#!/usr/bin/env python3
"""Check that every lyrics line of a PDF keeps a single baseline.

usage: check-baselines.py <file.pdf> [tolerance-pt]

pdftotext -bbox gives each word a box built from the font's ascent and
descent, not from its glyphs, so the words of one line share yMax exactly
when they share a baseline.  Words are grouped into lines by yMax (gaps
under 4pt join a line); a line whose yMax values spread more than the
tolerance is reported.
"""
import re, subprocess, sys

pdf = sys.argv[1]
tol = float(sys.argv[2]) if len(sys.argv) > 2 else 0.05
html = subprocess.run(["pdftotext", "-bbox", pdf, "-"], capture_output=True,
                      text=True, check=True).stdout
words = [(float(m.group(1)), float(m.group(2)), m.group(3))
         for m in re.finditer(r'<word xMin="[\d.]+" yMin="[\d.]+" xMax="([\d.]+)" '
                              r'yMax="([\d.]+)">([^<]*)</word>', html)]
words.sort(key=lambda w: w[1])
lines, current = [], []
for w in words:
    if current and w[1] - current[-1][1] > 4:
        lines.append(current)
        current = []
    current.append(w)
if current:
    lines.append(current)

# music glyphs (clefs, note heads) come out as odd characters: a line is
# lyrics when most of its words hold letters or are hyphens
def is_lyrics(line):
    letter = "A-Za-z\u00c0-\u00d6\u00d8-\u00f6\u00f8-\u024f"
    good = sum(1 for w in line
               if re.search(f"[{letter}]{{2}}|^-$|^[{letter}][^{letter}]?$", w[2]))
    return good * 2 >= len(line)
lines = [l for l in lines if is_lyrics(l)]

bad = 0
for i, line in enumerate(lines, 1):
    ys = [w[1] for w in line]
    spread = max(ys) - min(ys)
    text = " ".join(w[2] for w in sorted(line))
    status = "ok" if spread <= tol else "MISALIGNED"
    if spread > tol:
        bad += 1
    print(f"line {i}: spread {spread:.3f}pt {status}  {text[:70]}")
print(f"{len(lines)} lyrics lines, {bad} misaligned")
sys.exit(1 if bad else 0)
