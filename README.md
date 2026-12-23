# Olist Delivery Promise Analysis

**Business analyst case study · SQL (DuckDB) · Python · Real public e-commerce data**

How reliably does a marketplace keep the delivery date it promises customers, what does a broken promise cost in customer satisfaction, and where should operations act first?

---

## Business context

Olist connects small Brazilian sellers to major online marketplaces. At checkout, each customer is shown an estimated delivery date. This project treats that date as a **service promise** and analyses how often it is missed, why, and what the business should do about it.

The questions are the ones a business analyst would take to operations, logistics and seller-management stakeholders:

1. How often do delivered orders arrive after the promised date, and how late are they?
2. How strongly is a missed promise linked to poor reviews?
3. Which stage of fulfilment (payment approval, seller handling, carrier transit) accounts for the delay?
4. Which customer states and sellers contribute most to late orders?
5. Does a late first delivery reduce repeat purchases?
6. What should the business change, and how would success be measured?

## Data

Real, anonymised data from the public **Olist Brazilian E-Commerce dataset** ([source](https://github.com/olist/work-at-olist-data), MIT licence). **No synthetic data is used.**

- **Scope:** 96,203 delivered orders purchased between January 2017 and August 2018. Partial months at both ends of the raw data (2016 and Sep–Oct 2018) are excluded.
- **Grain:** one row per order. Reviews are reduced to the latest review per order.
- Details and download instructions: [data/README.md](data/README.md).

## Approach

| Step | What was done | Where |
|---|---|---|
| Data-quality checks | 11 rules on keys, missing timestamps, timestamp order, multi-seller orders and duplicate reviews, each with a documented handling decision | [sql/01_data_quality.sql](sql/01_data_quality.sql) |
| KPI definition | Promise-based lateness defined on calendar dates, stage timings, seller hand-off discipline | [docs/kpi_dictionary.md](docs/kpi_dictionary.md) |
| Analysis | CTEs, window functions (`ROW_NUMBER`, `LAG`, running totals, moving averages), conditional aggregation | [sql/](sql/) |
| Statistics | Chi-square and Fisher's exact test on repeat purchase | [src/run_analysis.py](src/run_analysis.py) |
| Reporting | Findings, root causes, recommendations, KPI monitoring plan | [docs/findings_and_recommendations.md](docs/findings_and_recommendations.md) |

## Key findings

| # | Finding | Evidence |
|---|---|---|
| 1 | **6.8% of delivered orders (6,531 of 96,203) arrived after the promised date.** When late, they were late by 10.6 days on average (median 7). | [kpi_summary.csv](outputs/tables/kpi_summary.csv) |
| 2 | **A missed promise is strongly linked to dissatisfaction.** Late orders average a **2.27** review score against **4.29** for on-time orders, and **62.4%** of reviewed late orders get 1–2 stars against 9.2%. Although late orders are only 6.7% of reviewed orders, they account for **32.6% of all 1–2 star reviews**. | [review_by_outcome.csv](outputs/tables/review_by_outcome.csv), [low_review_concentration.csv](outputs/tables/low_review_concentration.csv) |
| 3 | **Even small delays hurt.** Orders 1–3 days late average 3.29, and orders 4–7 days late average 2.10. Arriving very early does not raise scores much (4.32 for 15+ days early). | [review_by_promise_bucket.csv](outputs/tables/review_by_promise_bucket.csv) |
| 4 | **Carrier transit is the main source of delay.** Late orders spent 27.9 days in transit against 8.0 for on-time orders. Transit accounts for **86.8%** of the time gap, seller handling for 12.8%. | [stage_gap.csv](outputs/tables/stage_gap.csv) |
| 5 | **Late seller dispatch is a clear warning sign.** Orders handed to the carrier after the seller's shipping limit were late **21.1%** of the time, against **5.4%** otherwise. 27.7% of late orders involved a late seller hand-off. | [handoff_vs_late_delivery.csv](outputs/tables/handoff_vs_late_delivery.csv) |
| 6 | **Late orders are concentrated by state.** Rio de Janeiro (RJ) has a 12.1% late rate and **22.9% of all late orders**. SP and RJ together account for 50.7%. North-eastern states have the highest rates (Alagoas 21.5%, Maranhão 17.5%) but smaller volumes. | [state_performance.csv](outputs/tables/state_performance.csv) |
| 7 | **Performance breaks down in specific months.** The late rate reached 12.4% in Nov 2017, 14.1% in Feb 2018 and **19.0% in Mar 2018**, and monthly review scores fell in the same months (3.81 in Mar 2018). | [monthly_trend.csv](outputs/tables/monthly_trend.csv) |
| 8 | **No significant link with repeat purchase.** 2.45% of customers whose first delivery was late ordered again within 180 days, against 2.89% when it was on time (chi-square p = 0.12, Fisher p = 0.14). Repeat buying is rare overall (about 3%), so this dataset cannot show a retention effect. | [repeat_purchase.csv](outputs/tables/repeat_purchase.csv) |

![Review score by delivery relative to promise](outputs/figures/01_review_by_promise_bucket.svg)

![Monthly late-delivery rate and review score](outputs/figures/02_monthly_late_rate_and_reviews.svg)

![Stage durations](outputs/figures/03_stage_durations.svg)

![Late rate by state](outputs/figures/04_late_rate_by_state.svg)

![Seller hand-off](outputs/figures/05_seller_handoff.svg)

## Recommendations (summary)

1. **Make promise-keeping a headline KPI** and review it weekly alongside low-review share, because late orders drive about a third of dissatisfied reviews.
2. **Focus logistics work on carrier transit**, starting with the RJ lane and high-rate north-eastern states, through carrier performance reviews by lane.
3. **Manage seller dispatch:** flag orders not handed to the carrier by the shipping limit, and work a shortlist of 37 sellers with 30+ orders and a late rate of 15% or more.
4. **Plan capacity for peak and disruption months** (Nov 2017, Feb–Mar 2018) and run a root-cause review of those periods.
5. **Tell customers early when an order will miss its promise**, and test whether proactive notice protects review scores.
6. **Validate before investing in retention actions:** the repeat-purchase difference is not statistically significant here.

Full recommendations, owners, measures of success and limitations: [docs/findings_and_recommendations.md](docs/findings_and_recommendations.md).

## Repository structure

```
.
├── README.md
├── data/README.md                  # data source, licence, download
├── scripts/download_data.sh        # downloads the raw CSVs
├── sql/
│   ├── 00_load.sql                 # load CSVs into DuckDB
│   ├── 01_data_quality.sql         # data-quality checks
│   ├── 02_build_analysis_tables.sql# order-level analysis table and views
│   ├── 03_kpi_summary.sql          # headline KPIs
│   ├── 04_review_by_lateness.sql   # satisfaction vs promise outcome
│   ├── 05_stage_breakdown.sql      # approval / handling / transit
│   ├── 06_state_performance.sql    # performance by customer state
│   ├── 07_monthly_trend.sql        # monthly trend
│   ├── 08_seller_performance.sql   # seller dispatch and shortlist
│   └── 09_repeat_purchase.sql      # 180-day repeat purchase
├── src/run_analysis.py             # runs all SQL, writes tables, charts and summary
├── docs/
│   ├── kpi_dictionary.md
│   └── findings_and_recommendations.md
└── outputs/
    ├── tables/                     # query results (CSV)
    ├── figures/                    # charts (SVG)
    └── summary.json
```

## How to run

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
bash scripts/download_data.sh
python src/run_analysis.py
```

The script recreates every table in `outputs/tables/`, every chart in `outputs/figures/`, and `outputs/summary.json`.

## Skills demonstrated

Requirements framing · KPI design · Data-quality rules · SQL (CTEs, window functions, joins) · Python (Pandas, SciPy) · Root-cause analysis · Statistical testing · Stakeholder recommendations

## Author

Himanshu Raghav, Business Analyst · [LinkedIn](https://www.linkedin.com/in/himanshu-raghav2001)
