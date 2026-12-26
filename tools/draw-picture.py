"""Draws workers-setup.png, the picture in the README. Run: python3 tools/draw-picture.py
Needs rsvg-convert (Ubuntu: librsvg2-bin) and the Noto Sans and JetBrains Mono fonts."""
import subprocess
from pathlib import Path

PICTURE = Path(__file__).resolve().parents[1] / "workers-setup.png"
DEEP, INK, LIME, MIST, CORAL = "#00463c", "#0b1f1b", "#e6f5c8", "#eef4ef", "#e4553f"
SANS = "'Noto Sans', Arial, sans-serif"
MONO = "'JetBrains Mono', 'DejaVu Sans Mono', Menlo, monospace"
out = []


def text(x, y, s, size=28, fill=INK, weight=400, anchor="start", font=SANS):
    out.append(f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" font-weight="{weight}" '
               f'text-anchor="{anchor}" font-family="{font}">{s}</text>')


def rect(x, y, w, h, fill, r=22):
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"/>')


def arrow(x1, y1, x2, y2, color=INK, both=False):
    m = "c" if color == CORAL else "k"
    start = f' marker-start="url(#{m})"' if both else ""
    out.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="5"'
               f'{start} marker-end="url(#{m})"/>')


def page(x, y, name, lines):
    w, h, f = 400, 200, 44
    out.append(f'<path d="M{x} {y}h{w-f}l{f} {f}v{h-f}h-{w}z" fill="{LIME}"/>'
               f'<path d="M{x+w-f} {y}v{f}h{f}z" fill="#b9d58a"/>')
    text(x + 28, y + 52, name, 32, DEEP, 700, font=MONO)
    for i, l in enumerate(lines):
        text(x + 28, y + 98 + i * 38, l)


# Title and person
text(60, 104, "The workers setup", 68, INK, 700)
text(60, 158, "One main Claude Code session plans.", 30)
text(60, 198, "Fresh, separate sessions do the tasks.", 30)
out.append(f'<circle cx="930" cy="62" r="27" fill="{CORAL}"/>'
           f'<path d="M878 152a52 52 0 0 1 104 0z" fill="{CORAL}"/>')
text(860, 128, "You", 34, INK, 700, "end")
arrow(930, 174, 930, 236, both=True)

# Master session
rect(60, 250, 960, 160, DEEP)
text(96, 318, "Master session", 46, "#fff", 700)
text(96, 368, "Holds the plan, writes the briefs, checks the results.", 30, LIME)

# Files that pass between them
arrow(260, 410, 260, 446)
page(60, 460, "brief.md", ["the task and the facts,", "what it may change,", "how to check it"])
arrow(260, 660, 260, 706)
arrow(820, 720, 820, 674)
page(620, 460, "result.md", ["what it did,", "what it found,", "whether the check passed"])
arrow(820, 460, 820, 424)

# Workers
rect(60, 720, 960, 460, MIST)
text(90, 780, "Workers", 46, INK, 700)
text(990, 776, "$ worker coder brief.md", 27, DEEP, 400, "end", MONO)
text(90, 824, "Each one starts clean, does one task and stops.", 30)
cards = [("coder", "writes the code", "Opus"), ("reviewer", "checks the code", "Opus"),
         ("researcher", "searches the web", "Sonnet"), ("scout", "reads a lot, fast", "Haiku"),
         ("visual", "judges images", "Fable"), ("yours", "add your own", "any")]
for i, (name, job, model) in enumerate(cards):
    x, y = (90, 590)[i % 2], 852 + (i // 2) * 104
    rect(x, y, 400, 90, "#fff", 14)
    text(x + 24, y + 39, name, 31, DEEP, 700)
    text(x + 24, y + 73, job, 27)
    text(x + 376, y + 39, model, 27, "#4c625c", 400, "end")
arrow(494, 906, 576, 906, CORAL)
text(537, 888, "auto", 27, "#b93a27", 700, "middle")

# Three reasons
for x, head, a, b in [(60, "Small start", "about 5k tokens, none", "of the main chat"),
                      (390, "Boxed in", "writes in one folder; caps", "on turns, cost and time"),
                      (740, "Reviewed", "code changes get a", "second worker’s check")]:
    text(x, 1240, head, 36, DEEP, 700)
    text(x, 1282, a, 26)
    text(x, 1316, b, 26)

alt = ("A master session writes a brief file, a fresh worker does the task and returns a result file. "
       "Six kinds of worker; a coder's change goes to a reviewer automatically.")
marker = "".join(f'<marker id="{i}" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4.4" markerHeight="4.4" '
                 f'orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="{c}"/></marker>'
                 for i, c in (("k", INK), ("c", CORAL)))
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 1360" role="img" aria-label="{alt}">\n'
       f'<defs>{marker}</defs>\n<rect width="1080" height="1360" fill="#fff"/>\n' + "\n".join(out) + "\n</svg>\n")
subprocess.run(["rsvg-convert", "-w", "1080", "-o", PICTURE], input=svg.encode(), check=True)
