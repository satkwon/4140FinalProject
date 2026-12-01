"""Draw the subgroup forest plot as inline SVG and put it into the subgroup slide.

Run from the repository root, after code/05_subgroups.R:
    python3 presentation/make_subgroup_figure.py

Reads output/tables/subgroups.csv and replaces the <svg>...</svg> element in
presentation/deck/slides/subgroups.html, so the slide always shows the latest
numbers. Inline SVG (rather than a PNG) stays sharp and works both in the Slides
artifact and in the PDF built by presentation/build.py.
"""
import csv
import math
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
CSV = ROOT / "output" / "tables" / "subgroups.csv"
SLIDE = ROOT / "presentation" / "deck" / "slides" / "subgroups.html"
OUTCOME = "Death or dependence"

INK, MUTED, BAND, ACCENT = "#1A1A1A", "#555555", "#F0EFEA", "#B3541E"
FONT = "Inter, Arial, sans-serif"
W = 1664                     # slide content width
ROW = 32                     # height of one subgroup row
TOP = 44                     # header row
X_VAR, X_SUB = 0, 290        # label columns
PLOT_L, PLOT_R = 680, 1330   # plotting area
X_EST = 1490                 # right edge of the estimate column
X_P = 1664                   # right edge of the p-value column


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def main():
    rows = [r for r in csv.DictReader(CSV.open()) if r["outcome"] == OUTCOME]
    for r in rows:
        for k in ("n", "est", "se", "ci_lo", "ci_hi", "p_holm"):
            r[k] = float(r[k])
    # overall effect = n-weighted average of subgroup means within any one variable
    first_var = rows[0]["variable"]
    sub = [r for r in rows if r["variable"] == first_var]
    overall = sum(r["est"] * r["n"] for r in sub) / sum(r["n"] for r in sub)

    lo = math.floor(min(100 * r["ci_lo"] for r in rows) / 2) * 2
    hi = math.ceil(max(100 * r["ci_hi"] for r in rows) / 2) * 2
    lo, hi = min(lo, -2), max(hi, 2)
    sx = lambda v: PLOT_L + (100 * v - lo) / (hi - lo) * (PLOT_R - PLOT_L)
    sxp = lambda pp: PLOT_L + (pp - lo) / (hi - lo) * (PLOT_R - PLOT_L)
    nmax = max(r["n"] for r in rows)

    H = TOP + ROW * len(rows) + 44
    out = [f'<svg aria-label="Forest plot of the effect of aspirin on death or dependence by subgroup, '
           f'with 95% confidence intervals and Holm-adjusted p-values for equal effects" '
           f'width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="{FONT}">']
    # header
    out.append(f'<text x="{X_VAR}" y="28" font-size="24" font-weight="600" fill="{INK}">Subgroup</text>')
    out.append(f'<text x="{(PLOT_L + PLOT_R) / 2:.0f}" y="28" font-size="24" font-weight="600" fill="{INK}" '
               f'text-anchor="middle">Effect and 95% CI (pp)</text>')
    out.append(f'<text x="{X_EST}" y="28" font-size="24" font-weight="600" fill="{INK}" text-anchor="end">'
               f'Estimate</text>')
    out.append(f'<text x="{X_P}" y="28" font-size="24" font-weight="600" fill="{INK}" text-anchor="end">'
               f'Equal p</text>')
    # alternating bands per variable, variable labels and p-values
    variables = list(dict.fromkeys(r["variable"] for r in rows))
    y = TOP
    for i, v in enumerate(variables):
        vr = [r for r in rows if r["variable"] == v]
        h = ROW * len(vr)
        if i % 2 == 0:
            out.append(f'<rect x="0" y="{y}" width="{W}" height="{h}" fill="{BAND}"/>')
        out.append(f'<text x="{X_VAR + 12}" y="{y + 24}" font-size="24" font-weight="600" fill="{INK}">{esc(v)}</text>')
        out.append(f'<text x="{X_P - 12}" y="{y + 24}" font-size="24" fill="{INK}" text-anchor="end">'
                   f'{vr[0]["p_holm"]:.2f}</text>')
        y += h
    # reference lines
    y_end = TOP + ROW * len(rows)
    out.append(f'<line x1="{sxp(0):.1f}" y1="{TOP}" x2="{sxp(0):.1f}" y2="{y_end}" stroke="{MUTED}" '
               f'stroke-width="2" stroke-dasharray="6 6"/>')
    out.append(f'<line x1="{sx(overall):.1f}" y1="{TOP}" x2="{sx(overall):.1f}" y2="{y_end}" stroke="{ACCENT}" '
               f'stroke-width="3"/>')
    # subgroup rows
    for j, r in enumerate(rows):
        cy = TOP + ROW * j + ROW / 2
        out.append(f'<text x="{X_SUB}" y="{cy + 8:.0f}" font-size="24" fill="{INK}">{esc(r["level"])}</text>')
        e = 100 * r["est"]
        out.append(f'<text x="{X_EST}" y="{cy + 8:.0f}" font-size="24" fill="{INK}" text-anchor="end">'
                   f'{"−" if e < 0 else ""}{abs(e):.2f}</text>')
        out.append(f'<line x1="{sx(r["ci_lo"]):.1f}" y1="{cy}" x2="{sx(r["ci_hi"]):.1f}" y2="{cy}" '
                   f'stroke="{INK}" stroke-width="2.5"/>')
        s = 8 + 10 * math.sqrt(r["n"] / nmax)
        out.append(f'<rect x="{sx(r["est"]) - s / 2:.1f}" y="{cy - s / 2:.1f}" width="{s:.1f}" height="{s:.1f}" '
                   f'fill="{INK}"/>')
    # axis
    out.append(f'<line x1="{PLOT_L}" y1="{y_end}" x2="{PLOT_R}" y2="{y_end}" stroke="{INK}" stroke-width="2"/>')
    for t in range(lo, hi + 1, 2):
        out.append(f'<line x1="{sxp(t):.1f}" y1="{y_end}" x2="{sxp(t):.1f}" y2="{y_end + 8}" stroke="{INK}" stroke-width="2"/>')
        label = f"−{abs(t)}" if t < 0 else str(t)
        out.append(f'<text x="{sxp(t):.1f}" y="{y_end + 34}" font-size="22" fill="{INK}" text-anchor="middle">{label}</text>')
    out.append("</svg>")
    svg = "\n".join(out)

    html = SLIDE.read_text()
    new, k = re.subn(r"<svg .*?</svg>", lambda _: svg, html, count=1, flags=re.S)
    if k != 1:
        raise SystemExit(f"no <svg> element found in {SLIDE}")
    SLIDE.write_text(new)
    print(f"wrote forest plot ({len(svg) / 1024:.1f} KB) into {SLIDE.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
