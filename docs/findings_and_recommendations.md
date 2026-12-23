# Findings and recommendations

## 1. Problem statement

Customers are shown an estimated delivery date when they order. When that promise is broken, the customer experience suffers, and support contacts, refunds and poor public reviews tend to follow. This analysis measures how well the promise is kept, identifies where delays happen, and proposes actions for operations, logistics and seller management.

**Stakeholders:** Operations / fulfilment, Logistics and carrier management, Seller management, Customer experience and support, Marketplace leadership.

## 2. Scope and method

- Population: 96,203 delivered orders purchased from Jan 2017 to Aug 2018.
- An order is **late** if it reached the customer on a calendar day after the estimated delivery date (see [kpi_dictionary.md](kpi_dictionary.md)).
- Data-quality checks and handling decisions are in [outputs/tables/data_quality_checks.csv](../outputs/tables/data_quality_checks.csv). The main decisions:
  - 8 delivered orders without a customer delivery date were excluded.
  - 1,350 delivered orders have a carrier hand-off recorded before payment approval. They stay in the promise KPIs, but their stage timings are set to NULL.
  - 547 orders have more than one review; the latest review is used.
  - Orders that were not delivered (cancelled, still shipped, unavailable) are out of scope, because they have no delivery date to compare with the promise.

## 3. Findings

### 3.1 Promise performance
- 6,531 orders (6.8%) were delivered late; 93.2% were on time or early.
- Late orders arrived on average 10.6 days after the promise (median 7 days).
- Promises are conservative: the average promised lead time is 24.3 days, while the average actual delivery takes 12.5 days. On average, orders arrive 11.8 days before the promise.

### 3.2 Customer satisfaction
| Outcome | Orders | Avg review | 1–2 star share |
|---|---|---|---|
| On time or early | 89,672 | 4.29 | 9.2% |
| Late | 6,531 | 2.27 | 62.4% |

- Late orders are 6.7% of reviewed orders but produce **32.6% of all 1–2 star reviews**.
- The drop starts as soon as the promise is missed: 4.03 for delivery on the promised day, 3.29 for 1–3 days late, 2.10 for 4–7 days late, and about 1.7 for 8+ days late.
- Delivering much earlier than promised adds little (4.32 for 15+ days early against 4.20 for 1–7 days early). **Keeping the promise matters more than beating it by a wide margin.**

### 3.3 Where the time is lost
| Stage | On time or early (avg days) | Late (avg days) | Gap | Share of gap |
|---|---|---|---|---|
| Approval | 0.42 | 0.51 | 0.09 | 0.4% |
| Seller handling | 2.62 | 5.55 | 2.93 | 12.8% |
| Carrier transit | 7.99 | 27.90 | 19.91 | 86.8% |

Carrier transit is the dominant cause. Seller handling is the second contributor.

### 3.4 Seller dispatch
- Orders handed to the carrier after the shipping limit: 21.1% late (8,581 orders). Handed off on time: 5.4% late (87,621 orders).
- 27.7% of late orders (1,811 of 6,531) involved a late seller hand-off.
- 37 sellers with at least 30 orders have a late-delivery rate of 15% or more. Together they handled 2,766 seller-orders and account for 516 late seller-orders, about 7.9% of late orders. The shortlist is in [outputs/tables/seller_shortlist.csv](../outputs/tables/seller_shortlist.csv).

### 3.5 Geography
- RJ: 12,310 orders, 12.1% late (1.8 times the overall rate), 22.9% of all late orders.
- SP: 40,399 orders, 4.5% late, but still 27.8% of late orders because of its volume.
- SP and RJ together: 50.7% of late orders.
- Highest rates among states with 300+ orders: AL 21.5%, MA 17.5%, SE 15.4%, PI 13.9%, CE 13.8%. These states have long transit times (16–21 days).

### 3.6 Time
| Month | Late rate | Avg review |
|---|---|---|
| Nov 2017 | 12.4% | 3.99 |
| Feb 2018 | 14.1% | 3.88 |
| Mar 2018 | 19.0% | 3.81 |
| Jun 2018 | 1.2% | 4.31 |

The median monthly late rate is 4.5%. The spikes show that performance depends on period-specific conditions, which a root-cause review should identify (for example demand peaks, carrier capacity or external disruption). The dataset does not record the cause.

### 3.7 Repeat purchase
- Customers whose first delivery was late: 2.45% ordered again within 180 days (90 of 3,671).
- Customers whose first delivery was on time: 2.89% (1,491 of 51,594).
- Difference not statistically significant (chi-square p = 0.12; Fisher's exact p = 0.14).
- Conclusion: the data shows a clear satisfaction effect but **no measurable retention effect**. Repeat purchasing is low overall on this marketplace (about 3% of customers), which limits what this test can detect.

## 4. Recommendations

| # | Recommendation | Rationale | Suggested owner | Measure of success |
|---|---|---|---|---|
| 1 | Adopt **on-time delivery rate** and **low-review share** as weekly headline KPIs, reported by state and seller. | Late orders drive 32.6% of 1–2 star reviews. | Operations, with BI | Weekly KPI pack live; late rate tracked against target |
| 2 | Review **carrier performance by lane**, starting with RJ and the north-eastern states with the highest late rates. | Transit explains 86.8% of the delay gap; RJ alone has 22.9% of late orders. | Logistics | Lower late rate on priority lanes |
| 3 | Add an **exception alert for orders not handed to the carrier by the shipping limit**, and manage the 37 shortlisted sellers. | Late hand-off orders are late 21.1% of the time against 5.4%. | Seller management | Lower seller late hand-off rate; shortlisted sellers below 15% late |
| 4 | Run a **root-cause review of Nov 2017 and Feb–Mar 2018** and build a peak-period capacity plan. | Late rate reached 19.0% in Mar 2018. | Operations | No month above an agreed threshold (for example the 4.5% median plus a tolerance) |
| 5 | **Notify customers proactively** when an order is at risk of missing its promise, and test the effect on reviews with an A/B test. | Satisfaction falls as soon as the promise is missed, so managing expectations may help. | Customer experience | Review score of late orders in test vs control |
| 6 | Keep promised dates realistic but not padded further; focus on reliability rather than longer promises. | Very early delivery adds little satisfaction, and a broken promise costs a lot. | Product / logistics | Stable or lower late rate without longer promised lead times |
| 7 | Do not justify retention investment on this evidence alone; repeat the retention analysis with more recent data. | Repeat-purchase difference not significant. | Analytics | Updated retention analysis |

Targets above are proposals for stakeholders to agree. They are not commitments derived from the data.

## 5. Limitations

- Observational data: the links between lateness, reviews and seller hand-off are associations, not proven causes.
- Only delivered orders are analysed. Cancelled or undelivered orders may hide further service failures.
- Reviews are optional; 643 analysed orders have no review.
- The cause of the monthly spikes cannot be identified from this dataset.
- Seller figures count a multi-seller order once for each seller.
- Data covers 2017–2018 and may not reflect current logistics performance.
