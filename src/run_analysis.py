"""
Run the Olist delivery-promise analysis end to end.

Steps
1. Check the raw CSVs are present (see scripts/download_data.sh).
2. Load them into DuckDB and run the SQL files in sql/ in order.
3. Write query results to outputs/tables/ and charts to outputs/figures/.
4. Run the repeat-purchase significance test and write outputs/summary.json.

Usage:  python src/run_analysis.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import duckdb
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
from scipy import stats

ROOT = Path(__file__).resolve().parents[1]
DATA_DIR = ROOT / "data" / "raw"
SQL_DIR = ROOT / "sql"
TABLE_DIR = ROOT / "outputs" / "tables"
FIG_DIR = ROOT / "outputs" / "figures"

REQUIRED_FILES = [
    "olist_orders_dataset.csv",
    "olist_order_items_dataset.csv",
    "olist_order_reviews_dataset.csv",
    "olist_customers_dataset.csv",
]

# Each SQL file maps to the CSV name(s) its result sets are saved under.
OUTPUTS = {
    "01_data_quality.sql": ["data_quality_checks"],
    "03_kpi_summary.sql": ["kpi_summary"],
    "04_review_by_lateness.sql": ["review_by_outcome", "review_by_promise_bucket", "low_review_concentration"],
    "05_stage_breakdown.sql": ["stage_timing_by_outcome", "stage_gap"],
    "06_state_performance.sql": ["state_performance"],
    "07_monthly_trend.sql": ["monthly_trend"],
    "08_seller_performance.sql": ["handoff_vs_late_delivery", "late_orders_seller_handoff",
                                  "seller_volume_bands", "seller_shortlist"],
    "09_repeat_purchase.sql": ["repeat_purchase"],
}

BLUE, RED, GREY = "#2F5D8A", "#C0504D", "#8C8C8C"


def split_statements(sql: str) -> list[str]:
    """Split a script on semicolons that end a line (semicolons inside comments are ignored)."""
    stmts, buf = [], []
    for line in sql.splitlines():
        buf.append(line)
        if line.rstrip().endswith(";"):
            stmts.append("\n".join(buf))
            buf = []
    tail = "\n".join(buf).strip()
    if tail and not all(l.strip().startswith("--") or not l.strip() for l in buf):
        stmts.append(tail)
    return stmts


def run_sql_file(con: duckdb.DuckDBPyConnection, path: Path) -> list[pd.DataFrame]:
    sql = path.read_text().replace("{{data_dir}}", DATA_DIR.as_posix())
    results = []
    for stmt in split_statements(sql):
        res = con.execute(stmt)
        code = [l for l in stmt.splitlines() if l.strip() and not l.strip().startswith("--")]
        if code and code[0].strip().upper().startswith(("SELECT", "WITH")):
            results.append(res.df())
    return results


def style(ax, title, xlabel="", ylabel=""):
    ax.set_title(title, loc="left", fontsize=12, fontweight="bold")
    ax.set_xlabel(xlabel)
    ax.set_ylabel(ylabel)
    ax.spines[["top", "right"]].set_visible(False)


def make_charts(t: dict[str, pd.DataFrame]) -> None:
    # 1. Review score by how early or late the order arrived
    b = t["review_by_promise_bucket"]
    labels = [x.split(". ", 1)[1] for x in b["promise_bucket"]]
    colors = [BLUE if not l.endswith("late") else RED for l in labels]
    fig, ax = plt.subplots(figsize=(9, 5))
    bars = ax.bar(labels, b["avg_review_score"], color=colors)
    for bar, n in zip(bars, b["orders"]):
        ax.text(bar.get_x() + bar.get_width() / 2, bar.get_height() + 0.05,
                f"{bar.get_height():.2f}\nn={n:,}", ha="center", fontsize=8)
    ax.set_ylim(0, 5.4)
    ax.set_ylim(0, 5.4)
    style(ax, "Review score falls sharply once an order misses its promised date",
          "Delivery relative to promised date", "Average review score (1-5)")
    plt.xticks(rotation=20, ha="right")
    fig.tight_layout()
    fig.savefig(FIG_DIR / "01_review_by_promise_bucket.svg")
    plt.close(fig)

    # 2. Monthly late-delivery rate and review score
    m = t["monthly_trend"]
    fig, ax = plt.subplots(figsize=(10, 5))
    ax.plot(m["purchase_month"], m["late_rate"] * 100, marker="o", color=RED, label="Late-delivery rate (%)")
    style(ax, "Late deliveries spiked in Nov 2017 and Feb-Mar 2018", "Purchase month", "Late-delivery rate (%)")
    ax2 = ax.twinx()
    ax2.plot(m["purchase_month"], m["avg_review_score"], marker="s", color=BLUE, label="Average review score")
    ax2.set_ylabel("Average review score (1-5)")
    ax2.set_ylim(3.5, 4.6)
    ax2.spines[["top"]].set_visible(False)
    lines = ax.get_lines() + ax2.get_lines()
    ax.legend(lines, [l.get_label() for l in lines], loc="upper left", frameon=False)
    plt.setp(ax.get_xticklabels(), rotation=45, ha="right")
    fig.tight_layout()
    fig.savefig(FIG_DIR / "02_monthly_late_rate_and_reviews.svg")
    plt.close(fig)

    # 3. Stage durations for late vs on-time orders
    s = t["stage_timing_by_outcome"].set_index("delivery_outcome")
    stages = [("avg_approval_days", "Approval"), ("avg_handling_days", "Seller handling"),
              ("avg_transit_days", "Carrier transit")]
    fig, ax = plt.subplots(figsize=(8, 5))
    width = 0.38
    xs = range(len(stages))
    on = [s.loc["On time or early", c] for c, _ in stages]
    la = [s.loc["Late", c] for c, _ in stages]
    b1 = ax.bar([x - width / 2 for x in xs], on, width, color=BLUE, label="On time or early")
    b2 = ax.bar([x + width / 2 for x in xs], la, width, color=RED, label="Late")
    for bars in (b1, b2):
        for bar in bars:
            ax.text(bar.get_x() + bar.get_width() / 2, bar.get_height() + 0.3, f"{bar.get_height():.1f}",
                    ha="center", fontsize=9)
    ax.set_xticks(list(xs), [n for _, n in stages])
    style(ax, "Late orders lose most of their time in carrier transit", "", "Average days")
    ax.legend(frameon=False)
    fig.tight_layout()
    fig.savefig(FIG_DIR / "03_stage_durations.svg")
    plt.close(fig)

    # 4. Late-delivery rate by customer state (states with 300+ orders)
    st = t["state_performance"]
    st = st[st["ranked"]].sort_values("late_rate")
    overall = t["kpi_summary"]["late_delivery_rate"].iloc[0]
    fig, ax = plt.subplots(figsize=(8, 7))
    colors = [RED if r > overall else BLUE for r in st["late_rate"]]
    ax.barh(st["customer_state"], st["late_rate"] * 100, color=colors)
    ax.axvline(overall * 100, color=GREY, linestyle="--", label=f"Overall {overall:.1%}")
    style(ax, "Late-delivery rate by customer state (states with 300+ orders)", "Late-delivery rate (%)", "")
    ax.legend(frameon=False, loc="lower right")
    fig.tight_layout()
    fig.savefig(FIG_DIR / "04_late_rate_by_state.svg")
    plt.close(fig)

    # 5. Seller hand-off discipline
    h = t["handoff_vs_late_delivery"].sort_values("late_delivery_rate")
    fig, ax = plt.subplots(figsize=(7, 4.5))
    bars = ax.bar(h["seller_handoff"], h["late_delivery_rate"] * 100, color=[BLUE, RED], width=0.55)
    for bar, n in zip(bars, h["orders"]):
        ax.text(bar.get_x() + bar.get_width() / 2, bar.get_height() + 0.3,
                f"{bar.get_height():.1f}%\nn={n:,}", ha="center", fontsize=9)
    ax.set_ylim(0, max(h["late_delivery_rate"] * 100) * 1.3)
    style(ax, "Late carrier hand-off is linked to missed delivery promises", "",
          "Late-delivery rate (%)")
    fig.tight_layout()
    fig.savefig(FIG_DIR / "05_seller_handoff.svg")
    plt.close(fig)


def repeat_test(t: dict[str, pd.DataFrame]) -> dict:
    rp = t["repeat_purchase"].set_index("first_delivery")
    late, ontime = rp.loc["First delivery late"], rp.loc["First delivery on time or early"]
    table = [[int(late.repeat_customers), int(late.customers - late.repeat_customers)],
             [int(ontime.repeat_customers), int(ontime.customers - ontime.repeat_customers)]]
    chi2, p_chi, _, _ = stats.chi2_contingency(table, correction=False)
    _, p_fisher = stats.fisher_exact(table)
    return {"chi_square": round(float(chi2), 3), "p_value_chi_square": round(float(p_chi), 4),
            "p_value_fisher": round(float(p_fisher), 4)}


def main() -> int:
    missing = [f for f in REQUIRED_FILES if not (DATA_DIR / f).exists()]
    if missing:
        print(f"Missing data files: {missing}. Run scripts/download_data.sh first.", file=sys.stderr)
        return 1
    TABLE_DIR.mkdir(parents=True, exist_ok=True)
    FIG_DIR.mkdir(parents=True, exist_ok=True)

    con = duckdb.connect()
    tables: dict[str, pd.DataFrame] = {}
    for path in sorted(SQL_DIR.glob("*.sql")):
        results = run_sql_file(con, path)
        names = OUTPUTS.get(path.name, [])
        if len(results) != len(names):
            raise RuntimeError(f"{path.name}: expected {len(names)} result sets, got {len(results)}")
        for name, df in zip(names, results):
            df.to_csv(TABLE_DIR / f"{name}.csv", index=False)
            tables[name] = df
        print(f"ran {path.name}")

    make_charts(tables)
    test = repeat_test(tables)

    kpi = tables["kpi_summary"].iloc[0]
    summary = {
        "delivered_orders": int(kpi.delivered_orders),
        "late_orders": int(kpi.late_orders),
        "late_delivery_rate": float(kpi.late_delivery_rate),
        "repeat_purchase_test": test,
    }
    (ROOT / "outputs" / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")

    print("\nKPI summary")
    print(tables["kpi_summary"].T.to_string(header=False))
    print("\nRepeat-purchase test:", test)
    return 0


if __name__ == "__main__":
    sys.exit(main())
