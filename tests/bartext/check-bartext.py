"""Check the positions written by bartext-test.tex (one log file)."""
import re
import sys

pos = {}
for line in open(sys.argv[1], encoding="latin-1"):
    m = re.match(r"POS (\S+) (-?\d+) (-?\d+)", line)
    if m:
        pos[m.group(1)] = (int(m.group(2)), int(m.group(3)))
SP = 65536.0
fails = []
checks = 0


def close(a, b, what, tol=0.05):
    global checks
    checks += 1
    if abs(a - b) / SP > tol:
        fails.append(f"{what}: {a / SP:.3f}pt vs {b / SP:.3f}pt")


def centre(name):
    return (pos[name + "L"][0] + pos[name + "R"][0]) / 2


for text, bar in [("t1", "b1"), ("t2", "b2"), ("t3", "b3"), ("u3", "b3"), ("t5", "b5")]:
    for k in (text + "L", text + "R", bar + "L", bar + "R"):
        if k not in pos:
            fails.append(f"missing mark {k}")
            break
    else:
        close(centre(text), centre(bar), f"{text} centred on {bar}")
# same baseline as \zcharnote at the same pitch
if "zc" in pos and "t2L" in pos:
    close(pos["t2L"][1], pos["zc"][1], "t2 height = \\zcharnote{n}")
# two texts on one bar: 12 is one step above p (= 11)
if "t3L" in pos and "u3L" in pos and "zc" in pos:
    checks += 1
    step = pos["u3L"][1] - pos["t3L"][1]
    if not step > 0:
        fails.append("u3 (pitch 12) not above t3 (pitch p)")
# nothing on bar 4, and no text left over for later bars
checks += 1
if any(k.startswith(("t4", "u4")) for k in pos):
    fails.append("text on a bar without \\bartext")
for f in fails:
    print("FAIL", f)
print(f"bartext-test: {len(fails)} failures in {checks} checks")
sys.exit(1 if fails else 0)
