# KPI dictionary

All KPIs are calculated on the analysis population: orders with status `delivered`, a recorded customer delivery date, and a purchase date from 1 Jan 2017 to 31 Aug 2018 (96,203 orders).

| KPI | Definition | Why it matters |
|---|---|---|
| **Late delivery** | The order reached the customer on a calendar day after `order_estimated_delivery_date`. The estimated date is stored at 00:00, so dates, not timestamps, are compared; delivery at any time on the promised day counts as on time. | Measures whether the promise shown to the customer was kept. |
| **Late-delivery rate** | Late deliveries / delivered orders. | Main service-level KPI for operations and logistics. |
| **On-time delivery rate** | 1 − late-delivery rate. Includes early deliveries. | Headline promise-keeping KPI. |
| **Days vs promise** | Customer delivery date − estimated delivery date, in days. Negative = early. | Shows how early promises are kept and how late failures are. |
| **Days late (late orders only)** | Days vs promise, averaged over late orders only. | Size of the failure when it happens. |
| **Delivery time** | Customer delivery timestamp − purchase timestamp, in days. | End-to-end fulfilment speed. |
| **Promised lead time** | Estimated delivery date − purchase date, in days. | How much buffer the promise gives. |
| **Approval time** | Payment approval − purchase. | Payment-stage delay. |
| **Seller handling time** | Carrier hand-off − payment approval. | Seller-side delay. |
| **Carrier transit time** | Customer delivery − carrier hand-off. | Logistics-side delay. |
| **Seller late hand-off** | The order was handed to the carrier after its `shipping_limit_date` (latest limit across the order's items). | Seller dispatch discipline. |
| **Average review score** | Mean of the latest review score (1–5) per order. | Customer satisfaction. |
| **Low-review share** | Reviewed orders with a score of 1 or 2 / reviewed orders. | Dissatisfied customers. |
| **Share of all late orders** | A segment's late orders / all late orders. | Where improvement effort has the most volume to recover. |
| **180-day repeat rate** | Customers placing another order within 180 days of their first delivered order / customers in the cohort. Cohort: first delivered orders placed before 1 Mar 2018, so each has 180 days of follow-up. | Retention after the first delivery experience. |
