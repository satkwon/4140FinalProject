"""Build a standalone HTML file and a PDF from the slide sources in presentation/deck/.

Run from the repository root:
    python3 presentation/build.py

The slides are authored for the Claude Slides artifact (deck.json + deck.css +
slides/*.html). This script stitches them into one 1920x1080-per-page HTML file
and prints it to PDF with headless Google Chrome.
"""
import json
import pathlib
import shutil
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
DECK = HERE / "deck"
OUT_HTML = HERE / "slides.html"
OUT_PDF = HERE / "slides.pdf"

CHROME_CANDIDATES = [
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "google-chrome",
    "chromium",
    "chrome",
]

# Page setup plus browser equivalents of what the Slides renderer does itself
# (table hairlines, column alignment from the header row, hidden speaker notes).
PRINT_CSS = """
@page { size: 1920px 1080px; margin: 0; }
html, body { margin: 0; padding: 0; }
section { width: 1920px; height: 1080px; box-sizing: border-box; overflow: hidden;
          break-after: page; page-break-after: always; }
section > aside { display: none; }
table { border-collapse: collapse; }
th, td { padding: 0.35em 0.6em; }
table tr:first-child th { border-top: 2px solid currentColor; border-bottom: 1px solid currentColor; }
table tr:last-child td { border-bottom: 2px solid currentColor; }
table th { text-align: left; }
table.num td:not(:first-child) { text-align: center; }
ol, ul { margin-top: 0; }
"""


def main() -> int:
    index = json.loads((DECK / "deck.json").read_text())
    css = (DECK / "deck.css").read_text()
    fonts = "\n".join(
        f'<link rel="stylesheet" href="{face["href"]}">'
        for face in index.get("faces", {}).values()
        if "href" in face
    )
    slides = "\n".join(
        (DECK / "slides" / f"{sid}.html").read_text() for sid in index["order"]
    )
    OUT_HTML.write_text(
        f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{index.get("title", "Slides")}</title>
{fonts}
<style>
{css}
{PRINT_CSS}
</style>
</head>
<body>
{slides}
</body>
</html>
"""
    )
    print(f"wrote {OUT_HTML.relative_to(HERE.parent)}")

    chrome = next((c for c in CHROME_CANDIDATES if shutil.which(c) or pathlib.Path(c).exists()), None)
    if chrome is None:
        print("Chrome not found; skipping PDF. Open slides.html and print to PDF instead.")
        return 0
    subprocess.run(
        [chrome, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
         "--virtual-time-budget=5000", f"--print-to-pdf={OUT_PDF}", OUT_HTML.as_uri()],
        check=True,
        capture_output=True,
    )
    print(f"wrote {OUT_PDF.relative_to(HERE.parent)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
