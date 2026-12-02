# GA4 Digital Marketing Funnel Analysis

**Where is the funnel leaking, and which channels actually drive revenue?**
Three months of GA4 ecommerce data from the Google Merchandise Store, taken from
a 4.3 million-row BigQuery export to a four-page Power BI dashboard.

![SQL](https://img.shields.io/badge/SQL-BigQuery-4285F4?style=flat&logo=google-cloud&logoColor=white)
![PowerBI](https://img.shields.io/badge/Power%20BI-DAX-F2C811?style=flat&logo=powerbi&logoColor=black)
![Events](https://img.shields.io/badge/Events-4.3M-2D4A6B?style=flat)
![Status](https://img.shields.io/badge/Status-Completed-2A9D8F?style=flat)

---

## 🖥️ Dashboard Preview 

![Power BI Dashboard](assets/dashboard-1.png)

> *Four pages: funnel, channels, visitors and landing pages, products.*

---

## 🎯 The Problem

The Google Merchandise Store recorded 360,129 sessions and 4,848 orders between
1 November 2020 and 31 January 2021, a conversion rate of 1.35%.

The analysis finds where sessions stop, tests whether device, country, channel
or visit history explains it, and estimates how many orders each funnel step
would gain from a one-point improvement.

---

## 💡 Headline Insights

- **Nearly four in five sessions never see a product.** 283,109 sessions
  (78.6%) end without a product view, the largest loss in sessions. Once a session starts
  checkout, 43.6% go on to order.
- **Product views are the most valuable fix.** One more point of conversion
  into View Item is worth about **216 orders** at current order rates, against
  144 at Add to Cart.
  From 26 November, when add_to_cart is recorded every day, the order holds
  (169 and 105).
- **A third of revenue is credited to Self-Referral.** 92% of those sessions
  come from the store's own two web addresses: **$116,247**, 32.1% of all
  revenue, with no traceable outside source.
- **Checkout to payment is where channels split.** Referral, Self-Referral and
  Obfuscated get 76–78% of checkout sessions to payment; Direct, Other and Google
  Paid 34–40%.
- **Returning visitors carry the revenue.** They are 28.5% of sessions and
  67.5% of revenue, converting at 3.03% against 0.67%. Users with two sessions
  bought at 3.10% against 0.48% with one.
- **Device barely matters.** Bounce stays within 0.28 points across devices
  under three definitions, and conversion within 0.09.

---

## ⚠️ Six Data Defects Found

| Defect | What the data shows |
|---|---|
| Revenue missing from 26 Jan | Orders keep arriving (0.63–1.40% conversion) while order value falls to $0.00 on 31 Jan. January is short by about $14,000–$15,300 |
| Engaged flag changes on 29 Dec | GA4 bounce is 45.73% before and 9.31% after, while 10-second bounce rises |
| `add_to_cart` missing in November | Zero on 18 days (2–15 and 21–24 Nov); clean from 26 Nov |
| `session_engaged` stored two ways | 6–9% of events carry it as an integer instead of text |
| Unstable item categories | 140 of 396 products appear under more than one category; $24,713 sits in categories that name nothing |
| Repeated purchase events | 326 transaction IDs fire more than once, adding about $22,700 (6.3%) to revenue. Removing them moves no channel share by more than 0.4 points, so figures are reported as recorded |

Each one is documented with the query that found it: revenue, add_to_cart,
`session_engaged` and repeated purchases in
[`00_data_quality_checks.sql`](sql/00_data_quality_checks.sql), the engaged
flag in [`03_bounce_rate.sql`](sql/03_bounce_rate.sql), and categories in
[`_build_2_items.sql`](sql/_build_2_items.sql) and
[`09_product_analysis.sql`](sql/09_product_analysis.sql).

---

## 🧪 Methodology

**Validate first.** The sessions table is confirmed one row per session before any
rate is computed. Session revenue and item revenue are built separately and agree
to $55 on $362,165, and repeated purchase events are checked by transaction ID.

**Check every event by day.** Counting each funnel event per day is what exposed
the November add_to_cart gap, which is why cart-step figures are also given
from 26 November.

**Re-test under a different definition.** Bounce is computed three ways. The
device result held under all three; the monthly series did not, which is how the
29 December tracking change surfaced.

**Say only what the data shows.** Where the export can't show a cause (why the
store refers to itself, why shipping-stage sessions stop), the finding says so.

---

## 🧰 What This Demonstrates

**SQL (BigQuery)**: `UNNEST` on nested event parameters and item arrays, `ARRAY_AGG ... IGNORE NULLS` for session attribution, window functions with `QUALIFY`, `GROUP BY ROLLUP`, persistent UDFs, conditional aggregation across 17 event types

**Power BI / DAX**: a sessions table related to items, date and user tables, plus disconnected stage tables; `SWITCH` over `SELECTEDVALUE`, `CALCULATE` with `KEEPFILTERS` and `REMOVEFILTERS`, two periods compared on one visual

**Analytics judgement**: ranking funnel steps by orders gained rather than by drop-off size, tracing a channel back to its sources, and reporting data defects instead of hiding them

---

## 🔧 Pipeline

```
BigQuery (query in place) → 2 table builds → 13 analysis files → Power BI → dashboard + deck
```

**Data:** `bigquery-public-data.ga4_obfuscated_sample_ecommerce` · 1 Nov 2020 – 31 Jan 2021 (92 days) · 4,295,584 events
**Outputs:** `sessions` (360,129 rows), `items` (16,003 rows), 15 SQL files, `.pbix`, 14-slide deck

> **Notes:** GA4 `session_start` events carry no source, so channel comes from the
> first non-null source in each session. Country appears unlinked to traffic
> source in this obfuscated sample, so results by country describe the sample,
> not real markets. Limitations and how to run the queries are in
> [the SQL notes](sql/README.md).

---

## 📂 More Detail

- **SQL:** [`/sql`](sql/): two table builds and thirteen analysis files, each with its results and what they show
- **Dashboard:** [`.pbix`](dashboard/ga4_funnel_analysis.pbix) · [PDF export](dashboard/ga4_funnel_analysis.pdf)
- **Presentation:** [`GA4_Funnel_Analysis.pptx`](presentation/GA4_Funnel_Analysis.pptx)

---

**Rupsa Chaudhuri** · [LinkedIn](https://www.linkedin.com/in/rupsa-chaudhuri/) · [GitHub](https://github.com/rupsa723)
