#!/usr/bin/env python3
"""Compare the tables and examples in the docs with ovos-i2csound and install.sh."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = (ROOT / "ovos-i2csound").read_text()
INSTALL = (ROOT / "install.sh").read_text()

# Device keys whose addresses decide each platform name.
KEYS = {
    "MARK1": ("WM8XXX",),
    "WM8960": ("WM8XXX", "RESPEAKER4"),
    "RESPEAKER4": ("RESPEAKER4", "RESPEAKER6"),
    "RESPEAKER6": ("RESPEAKER4", "RESPEAKER6"),
    "ADAFRUIT": ("ADAFRUIT",),
    "SJ201V6": ("TAS5806", "SJ201LED"),
    "SJ201V10": ("TAS5806", "SJ201LED"),
    "AIYVOICEBONNET": ("AIYVOICEBONNET",),
    "HIFIBERRYPRO": ("HIFIBERRYPRO",),
}

failures = []


def page(name):
    return (ROOT / name).read_text()


def ticks(text):
    return re.findall(r"`([^`]+)`", text)


def rows(text, header):
    """Cells of each body row of the table whose header line starts with `header`."""
    lines = text.splitlines()
    start = next(i for i, line in enumerate(lines) if line.startswith(header)) + 2
    out = []
    for line in lines[start:]:
        if not line.startswith("|"):
            break
        out.append([cell.strip() for cell in line.strip("|").split("|")])
    return out


def check(label, documented, source):
    print(f"compared {label}")
    if documented != source:
        failures.append(f"{label}\n  docs:   {documented}\n  source: {source}")


devices = dict(re.findall(r"\[(\w+)\]=([0-9a-f]{2})\b", SCRIPT))
names = set(re.findall(r'i2c_device_name="(\w+)"', SCRIPT))

# Top-level blocks of main(): which overlays and mixer cards belong to which name.
overlays = {n: set() for n in names}
cards = {n: set() for n in names}
for block in re.findall(r"^    if .*?^    fi$", SCRIPT, re.M | re.S):
    for name in set(re.findall(r'i2c_device_name="(\w+)"', block)):
        if "WM8XXX based HAT" in block:
            continue
        overlays[name] |= set(re.findall(r"^\s*dtoverlay (\S+)", block, re.M))
        cards[name] |= set(re.findall(r'amixer -c "(\w+)"', block))

boards = page("docs/boards.md")

detection = {ticks(r[3])[0]: set(ticks(r[1])) for r in rows(boards, "| Board |")}
check("names in the detection table", set(detection), names)
check("addresses in the detection table", detection,
      {n: {f"0x{devices[k]}" for k in KEYS[n]} for n in names})

actions = {}
mixers = {}
for r in rows(boards, "| Name | Overlays |"):
    for name in ticks(r[0]):
        actions[name] = set(ticks(r[1]))
        mixers[name] = set(ticks(r[2]))
check("overlays", actions, overlays)
check("mixer cards", mixers, cards)

body = re.search(r"^dkms_driven\(\) \{.*?^\}", SCRIPT, re.M | re.S).group(0)
signals = {}
for name, case in re.findall(r"^        (\w+)\)\n(.*?);;", body, re.M | re.S):
    signals[name] = set(re.findall(r"dkms_(?:loaded|card) (\w+); then", case))
    signals[name] |= set(re.findall(r"/drivers/([\w-]+)", case))
check("DKMS signals", {ticks(r[0])[0]: set(ticks(r[1]))
                       for r in rows(boards, "| Name | The DKMS")}, signals)

values = re.search(r"^## Values\n(.*?)^## ", page("docs/platform-file.md"), re.M | re.S).group(1)
check("platform file values", set(re.findall(r"^- `(\w+)`", values, re.M)), names)

dirs = dict(re.findall(r"local (\w+_dir)=(\S+)", INSTALL))
copies = {src: f"{dirs[var]}/{dst}" for src, var, dst in
          re.findall(r'copy_file "\$PWD/(\S+?)" "\$(\w+)/(\S+?)"', INSTALL)}
check("installed files", {ticks(r[0])[0]: ticks(r[1])[0]
                          for r in rows(page("docs/install.md"), "| File |")}, copies)

blocks = re.findall(r"^```text\n(.*?)\n```$", page("README.md"), re.M | re.S)
done = re.search(r'echo "(Installation complete[^"]*)"', INSTALL).group(1)
check("install.sh last line in README", blocks[0], done)
check("example platform name in README", blocks[1] in names, True)

linked = set(re.findall(r"\]\(([a-z0-9-]+\.md)\)", page("docs/index.md")))
check("pages in the index", linked,
      {p.name for p in (ROOT / "docs").glob("*.md") if p.name != "index.md"})

for failure in failures:
    print(f"DIFF {failure}")
print(f"differences: {len(failures)}")
sys.exit(1 if failures else 0)
