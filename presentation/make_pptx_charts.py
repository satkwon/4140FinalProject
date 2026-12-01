"""Draw the charts for the PowerPoint deck from the analysis output tables.

Run from the repository root, after code/03 to code/06:
    python3 presentation/make_pptx_charts.py

Writes presentation/pptx_charts/*.png, each sized to its picture frame in
"Does Aspirin Help After a Stroke, and for Whom.pptx" and styled to match the
deck (cream background, navy text, blue for the highlighted estimates).
"""
import csv
import pathlib

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
TAB = ROOT / "output" / "tables"
OUT = ROOT / "presentation" / "pptx_charts"
OUT.mkdir(exist_ok=True)

BG, BAND = "#F7F5F0", "#ECE8DF"
NAVY, MUTED, GRID = "#14213D", "#4A5568", "#DDDAD2"
BLUE, BLUE_LIGHT = "#2A6FDB", "#86A9E6"
GREY, GREY_LIGHT = "#7D8799", "#B9BEC8"
DPI = 250
plt.rcParams.update({
    "font.family": ["Helvetica Neue", "Helvetica", "Arial"],
    "font.size": 13, "text.color": NAVY, "axes.labelcolor": MUTED,
    "xtick.color": MUTED, "ytick.color": MUTED, "axes.edgecolor": GRID,
    "figure.facecolor": BG, "axes.facecolor": BG, "savefig.facecolor": BG,
})


def read(name):
    return list(csv.DictReader((TAB / name).open()))


def fig(w, h):
    f, ax = plt.subplots(figsize=(w, h), dpi=DPI)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.tick_params(length=0)
    return f, ax


def save(f, name):
    f.savefig(OUT / name, dpi=DPI)
    plt.close(f)
    print("wrote", (OUT / name).relative_to(ROOT))


def minus(x, d=2):
    s = f"{abs(x):.{d}f}"
    return ("−" if x < 0 else "") + s


# ---- slide 3: covariate balance (frame 7.36 x 4.17 in) ----------------------
def balance():
    rows = read("balance.csv")
    smd = np.array([float(r["smd"]) for r in rows])
    f, ax = fig(7.36, 4.17)
    ax.axvspan(-0.1, 0.1, color=BAND, zorder=0)
    for x in (-0.1, 0.1):
        ax.axvline(x, color="#A09E96", ls=(0, (3, 3)), lw=1)
    ax.axvline(0, color=MUTED, lw=1.2)
    rng = np.random.default_rng(4140)
    y = rng.uniform(0.25, 0.75, len(smd))
    ax.scatter(smd, y, s=55, color=BLUE, edgecolor="white", linewidth=1, zorder=3)
    i = int(np.argmax(np.abs(smd)))
    ax.annotate(f"Largest: atrial fibrillation, {abs(smd[i]):.3f}", xy=(smd[i], y[i]),
                xytext=(0.035, 0.9), fontsize=13, color=NAVY,
                arrowprops=dict(arrowstyle="-", color=MUTED, lw=0.8))
    ax.text(0.097, 0.06, "±0.1 rule of thumb", ha="right", fontsize=12, color=MUTED)
    ax.set_xlim(-0.12, 0.12); ax.set_ylim(0, 1); ax.set_yticks([])
    ax.set_xticks([-0.1, -0.05, 0, 0.05, 0.1])
    ax.set_xticklabels(["−0.10", "−0.05", "0.00", "0.05", "0.10"])
    ax.set_xlabel(f"Standardized difference, aspirin vs. control ({len(smd)} covariate columns)")
    f.tight_layout()
    save(f, "balance.png")


# ---- slide 5: every estimate of the average effect (frame 7.92 x 4.10 in) ----
def estimates():
    ra = {r["spec"]: r for r in read("regression_adjustment.csv") if r["outcome"] == "Death or dependence"}
    dml = [r for r in read("ipw_dml.csv") if r["outcome"] == "Death or dependence"]
    pick = lambda m, i, s, l: next(r for r in dml if r["method"] == m and r["impl"] == i and r["set"] == s and r["learner"] == l)
    rows = [("Difference in means", ra["Diff. in means"], False), None]
    rows += [(f"CRA, set {k}", ra[f"CRA, Set {k}"], False) for k in (1, 2, 3)] + [None]
    rows += [(f"IRA, set {k}", ra[f"IRA, Set {k}"], k == 3) for k in (1, 2, 3)] + [None]
    rows += [("IPW, estimated propensity", pick("IPW", "hand", "Set 3", "Logit"), False), None]
    rows += [(f"DML (AIPW), {l.lower()}", pick("DML-AIPW", "hand", "Set 3", l), l == "Lasso")
             for l in ("Logit", "Lasso", "Random forest", "Boosting")]
    f, ax = fig(7.92, 4.10)
    y = 0
    ticks, labels = [], []
    for row in rows:
        if row is None:
            y -= 0.45
            continue
        lab, r, hi = row
        est, lo, up = (100 * float(r[k]) for k in ("est", "ci_lo", "ci_hi"))
        se = 100 * float(r["se"])
        ax.plot([lo, up], [y, y], color=BLUE_LIGHT if hi else GREY_LIGHT, lw=3, solid_capstyle="round", zorder=2)
        ax.scatter([est], [y], s=55, color=BLUE if hi else GREY, edgecolor="white", linewidth=1, zorder=3)
        ax.text(1.0, y, f"{minus(est)}  ({se:.2f})", va="center", fontsize=12,
                color=NAVY if hi else MUTED, transform=ax.get_yaxis_transform())
        ticks.append(y); labels.append((lab, hi))
        y -= 1
    ax.set_yticks(ticks)
    ax.set_yticklabels([l for l, _ in labels], fontsize=12.5)
    for t, (_, hi) in zip(ax.get_yticklabels(), labels):
        t.set_color(NAVY); t.set_fontweight("bold" if hi else "normal")
    ax.axvline(0, color=MUTED, lw=1.2)
    for x in (-3, -2, -1):
        ax.axvline(x, color=GRID, lw=0.8, zorder=0)
    ax.set_xlim(-3.3, 0.35)
    ax.set_xticks([-3, -2, -1, 0]); ax.set_xticklabels(["−3", "−2", "−1", "0"])
    ax.text(1.0, ticks[0] + 0.9, "Estimate (SE)", fontsize=12, color=MUTED, transform=ax.get_yaxis_transform())
    ax.set_xlabel("Effect on P(dead or dependent at 6 months), percentage points")
    f.subplots_adjust(left=0.31, right=0.80, top=0.93, bottom=0.14)
    save(f, "estimates.png")


# ---- slide 6: propensity overlap, logit (frame 4.31 x 2.22 in) --------------
def overlap():
    rows = [r for r in read("propensity_scores.csv") if r["learner"] == "Logit"]
    p = np.array([float(r["pscore"]) for r in rows]); d = np.array([int(r["D"]) for r in rows])
    bins = np.linspace(0.2, 0.8, 61)
    h1, _ = np.histogram(p[d == 1], bins); h0, _ = np.histogram(p[d == 0], bins)
    h1 = h1 / h1.sum(); h0 = h0 / h0.sum()
    f, ax = fig(4.31, 2.22)
    w = bins[1] - bins[0]
    ax.bar(bins[:-1], h1, width=w * 0.92, align="edge", color=BLUE)
    ax.bar(bins[:-1], -h0, width=w * 0.92, align="edge", color=GREY)
    ax.axhline(0, color=NAVY, lw=0.8)
    ax.axvline(0.5, color=NAVY, ls=(0, (3, 3)), lw=1)
    top = max(h1.max(), h0.max())
    ax.text(0.22, top * 0.65, "Aspirin", fontsize=11, color=BLUE, fontweight="bold")
    ax.text(0.22, -top * 0.85, "Control", fontsize=11, color=GREY, fontweight="bold")
    ax.set_yticks([]); ax.set_xlim(0.2, 0.8)
    ax.set_xticks([0.2, 0.35, 0.5, 0.65, 0.8])
    ax.set_xlabel("Estimated propensity score (logit, all covariates)", fontsize=11)
    ax.tick_params(labelsize=10.5)
    f.tight_layout(pad=0.4)
    save(f, "overlap.png")


# ---- slide 7: subgroup forest plot (frame 8.97 x 3.61 in) -------------------
def subgroups():
    rows = [r for r in read("subgroups.csv") if r["outcome"] == "Death or dependence"]
    order = list(dict.fromkeys(r["variable"] for r in rows))
    overall = sum(float(r["est"]) * float(r["n"]) for r in rows if r["variable"] == order[0]) / \
        sum(float(r["n"]) for r in rows if r["variable"] == order[0])
    cols = [order[:3], order[3:]]
    f, axes = plt.subplots(1, 2, figsize=(8.97, 3.61), dpi=DPI)
    for ax, variables in zip(axes, cols):
        for s in ("top", "right", "left"):
            ax.spines[s].set_visible(False)
        ax.tick_params(length=0)
        y = 0
        for v in variables:
            vr = [r for r in rows if r["variable"] == v]
            hi = v == "Consciousness"
            ax.text(-0.02, y, v, transform=ax.get_yaxis_transform(), ha="right", va="center",
                    fontsize=11.5, fontweight="bold", color=BLUE if hi else NAVY)
            ax.text(1.0, y, f"p {float(vr[0]['p_equal']):.2f} · Holm {float(vr[0]['p_holm']):.2f}",
                    transform=ax.get_yaxis_transform(), ha="right", va="center", fontsize=10.5,
                    color=NAVY if hi else MUTED)
            y -= 1
            for r in vr:
                est, lo, up = (100 * float(r[k]) for k in ("est", "ci_lo", "ci_hi"))
                ax.plot([lo, up], [y, y], color=BLUE_LIGHT if hi else GREY_LIGHT, lw=2.6, solid_capstyle="butt")
                ax.scatter([est], [y], marker="s", s=42, color=BLUE if hi else GREY, zorder=3)
                ax.text(-0.02, y, r["level"].replace(" (POCS, OTH)", ""), transform=ax.get_yaxis_transform(), ha="right",
                        va="center", fontsize=10.5, color=MUTED)
                y -= 1
        ax.axvline(0, color=MUTED, lw=1.1)
        ax.axvline(100 * overall, color="#A09E96", ls=(0, (3, 3)), lw=1)
        for x in (-6, -4, -2, 2, 4, 6):
            ax.axvline(x, color=GRID, lw=0.7, zorder=0)
        ax.set_xlim(-7, 8); ax.set_ylim(y + 0.4, 0.8); ax.set_yticks([])
        ax.set_xticks([-6, -4, -2, 0, 2, 4, 6]); ax.set_xticklabels(["−6", "−4", "−2", "0", "2", "4", "6"], fontsize=10.5)
        ax.set_xlabel("Effect within subgroup, pp (95% CI)", fontsize=10.5)
    axes[0].text(100 * overall, 1.02, f"overall {minus(100 * overall)}", transform=axes[0].get_xaxis_transform(),
                 ha="center", fontsize=10, color=MUTED)
    f.subplots_adjust(left=0.205, right=0.985, wspace=0.62, top=0.93, bottom=0.15)
    save(f, "subgroups.png")


# ---- slides 9 and 10: effect by fifth of predicted risk (7.36 x 4.17 in) ----
def fifths_chart(series, name, overall):
    f, ax = fig(7.36, 4.17)
    ref = series[-1][2]
    for x in range(-20, 25, 4):
        ax.axhline(x, color=GRID, lw=0.7, zorder=0)
    ax.axhline(0, color=MUTED, lw=1.2)
    ax.axhline(overall, color="#A09E96", ls=(0, (3, 3)), lw=1)
    offsets = np.linspace(-0.16, 0.16, len(series)) if len(series) > 1 else [0]
    lows, highs = [], []
    for (label, color, rows), dx in zip(series, offsets):
        xs = np.arange(1, 6) + dx
        est = [100 * float(r["est"]) for r in rows]
        lo = [100 * float(r["ci_lo"]) for r in rows]; hi = [100 * float(r["ci_hi"]) for r in rows]
        lows += lo; highs += hi
        ax.vlines(xs, lo, hi, color=color[1], lw=3, zorder=2)
        ax.scatter(xs, est, s=70, color=color[0], edgecolor="white", linewidth=1.2, zorder=3, label=label)
    risk = [100 * float(r["control_risk"]) for r in ref]
    labels = [f"Q{q}\n{'best' if q == 1 else 'worst' if q == 5 else ''}\n{risk[q - 1]:.0f}% risk".replace("\n\n", "\n")
              for q in range(1, 6)]
    ax.set_xticks(range(1, 6)); ax.set_xticklabels(labels, fontsize=11.5)
    lo_lim = np.floor(min(lows + [overall]) / 2) * 2 - 1; hi_lim = np.ceil(max(highs) / 2) * 2 + 1
    ax.set_ylim(lo_lim, hi_lim); ax.set_xlim(0.5, 5.5)
    ax.text(5.47, overall - (hi_lim - lo_lim) * 0.012, "overall effect", fontsize=11, color=MUTED, ha="right", va="top")
    ax.set_ylabel("Effect, percentage points")
    yt = ax.get_yticks()
    ax.set_yticks(yt); ax.set_yticklabels([minus(t, 0) for t in yt])
    ax.set_ylim(lo_lim, hi_lim)
    if len(series) > 1:
        ax.legend(loc="upper center", ncol=len(series), frameon=False, fontsize=12, bbox_to_anchor=(0.5, 1.08))
    f.tight_layout()
    save(f, name)


def prognosis():
    rows = read("prognosis.csv")
    get = lambda m, s: sorted([r for r in rows if r["model"] == m and r["scoring"] == s], key=lambda r: int(r["fifth"]))
    overall = 100 * float(next(r for r in read("ipw_dml.csv") if r["method"] == "Diff. in means"
                               and r["outcome"] == "Death or dependence")["est"])
    fifths_chart([("Naive (same patients)", (GREY, GREY_LIGHT), get("Random forest", "Naive")),
                  ("Cross-fit", (BLUE, BLUE_LIGHT), get("Random forest", "Cross-fit"))],
                 "prognosis_naive_vs_crossfit.png", overall)
    fifths_chart([("Cross-fit logit", (BLUE, BLUE_LIGHT), get("Logit", "Cross-fit"))],
                 "prognosis_fifths.png", overall)


if __name__ == "__main__":
    balance(); estimates(); overlap(); subgroups(); prognosis()
