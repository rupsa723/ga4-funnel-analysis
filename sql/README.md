# SQL analysis: GA4 Digital Marketing Funnel Analysis

Google Merchandise Store, 1 November 2020 to 31 January 2021, from
`bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`.

Most queries run against `ga4_analysis.sessions` (360,129 rows, one per session)
and `ga4_analysis.items` (16,003 rows, one per line item per purchase). Seven
queries go back to the raw export where the session tables cannot answer the
question; their file headers say so. Prefix the dataset with your project ID if
BigQuery does not resolve `ga4_analysis` by default.

## The sequence

Run the two build files first, in order. `_build_1_sessions.sql` defines the two
URL functions and creates the session table; `_build_2_items.sql` creates the
line-item table. Every derived column is computed during the build, because a
BigQuery project without billing cannot run DML, so a schema change means
re-running the build.

The numbered files then run in order.

| # | File | Question | What the data shows |
|---|---|---|---|
| — | `_build_1_sessions.sql`, `_build_2_items.sql` | Build the two tables | 360,129 sessions; 16,003 item rows that agree with session revenue to $55 |
| 00 | `00_data_quality_checks.sql` | Can the tables be trusted? | Grain holds; four of the six data defects are found here (below) |
| 01 | `01_funnel_analysis.sql` | Where does the funnel lose people? | 78.6% of sessions never view a product. One more point of conversion into View Item is worth 216 orders at current order rates, the most of any step |
| 02 | `02_channel_attribution.sql` | Where does the traffic come from? | Self-Referral is the top revenue channel; 92% of its sessions come from the store's own two web addresses ($116,247) |
| 03 | `03_bounce_rate.sql` | Does the traffic engage, and can bounce be trusted? | Flat across devices; the engaged flag changes on 29 December |
| 04 | `04_bounce_rate_by_channel.sql` | Does traffic source explain bounce? | Bounce runs 25.05% to 44.24% across attributed channels (19 points), against 0.26 across devices on GA4 bounce (0.28 at most across all three definitions) |
| 05 | `05_monthly_trend.sql` | How does the picture move across the window? | December peaks at $160,525; January revenue is understated by a tracking defect |
| 06 | `06_funnel_by_channel.sql` | Does channel explain where the funnel leaks? | At checkout to payment: 76–78% for Referral, Self-Referral and Obfuscated, 34–40% for Direct, Other and Google Paid |
| 07 | `07_revenue_by_device.sql` | Does device explain anything? | Almost nothing: conversion within 0.09 points; tablet order value is lower ($63.29, 104 orders) |
| 08 | `08_new_vs_returning.sql` | Does visit history explain anything? | Returning sessions are 28.53% of sessions and 67.47% of revenue |
| 09 | `09_product_analysis.sql` | What did people buy? | Apparel is 47.42% of item revenue; no product exceeds 3.81%; categories are unstable |
| 10 | `10_landing_page_analysis.sql` | Where do sessions arrive? | Three entry pages take 23.4% of sessions and 3.9% of revenue |
| 11 | `11_checkout_abandonment.sql` | What happens to sessions closest to buying? | 60.75% of cart sessions never start checkout; 76.76% of those stopping after shipping are new visitors |
| 12 | `12_geography_analysis.sql` | Does geography explain anything? | Not testable here: country appears unlinked to traffic source in this sample |

Each file follows the same shape: a header with its step and question, then per
query a one-line purpose, the SQL, the result it returned, and what that result
shows. Recommendations and presentation notes are kept out of the query files.

## Headline figures

| Metric | Value |
|---|---|
| Sessions / users | 360,129 / 270,154 |
| Orders | 4,848 |
| Revenue | $362,165 as recorded (item table agrees at $362,110); about $22,700 of it is repeated purchase events |
| Conversion rate | 1.35% all sessions · 1.83% attributed · 0.79% passing every stage in one session |
| Average order value | $74.70 |
| Channel coverage | 73.53% |
| Bounce rate (GA4) | 32.82% pooled; 45.73% before 29 Dec and 9.31% after (see 03) |

## Defects found in the data

- **Revenue is missing on orders from 26 January 2021.** Orders continue at
  0.63–1.40% conversion while order value falls to $0.00 on 31 January.
  January revenue is short by about $14,000–$15,300. 402 orders in the window
  carry $0 revenue, and none of them has a real item row.
  `00` QUERY 1, 6 and 9, `05` QUERY 2.
- **The engaged flag changes on 29 December 2020.** GA4 bounce is 45.73% before
  and 9.31% after, while 10-second bounce rises from 50.89% to 58.49%.
  `03` QUERY 4–6.
- **`add_to_cart` is missing in November.** It is zero on 18 days (2–15 and
  21–24 Nov) and below checkout on most of 1–25 Nov; it is clean from
  26 November. Anything using the cart step is also given from 26 November.
  `00` QUERY 8, `01` QUERY 4–5.
- **`session_engaged` is stored as an integer on 6–9% of events**, and the
  build reads only the string value. `00` QUERY 7.
- **`item_category` is not stable per product.** 140 of 396 products appear
  under more than one category, and $24,713 sits in categories that name
  nothing, so category totals are approximate. `_build_2_items`
  STATEMENT 2, `09` QUERY 2–3.
- **Purchase events repeat.** 326 transaction IDs fire more than once, 311 of
  them with the same revenue at a later time, adding about $22,700 (6.3%) to
  revenue, mostly in November. Removing them moves no channel share by more
  than 0.4 points, so revenue is reported as recorded. 906 purchase events have
  no transaction ID and can't be checked. `00` QUERY 10–11.

## Structural limitations

- GA4 exports carry no cost data, so return on ad spend can't be computed.
- `session_start` carries no source; channel comes from the first non-null
  source anywhere in the session.
- The channel rules file every Google-owned or store referral under
  Self-Referral, so 8% of its sessions are other Google sites such as
  analytics.google.com (`02` QUERY 3).
- 26.47% of sessions carry no channel. They average 1.51 page views and 11.5
  seconds, and produced one order ($12). Channel comparisons use attributed
  sessions.
- `add_shipping_info` fires with `begin_checkout` on 99.98% of sessions, so the
  funnel has six real stages.
- 5,272 sessions (1.46%) have no `session_start` event. They carry more events
  and convert at 1.95%, so they are kept.
- 409 orders carry a `(not set)` item row with no quantity and no revenue
  (448 placeholder rows).
- Abandoned cart contents can't be recovered; the items table is built from
  purchase events only.
- `user_pseudo_id` is a cookie, so one person on two devices counts as two users.
- Country appears unlinked to traffic source in this obfuscated sample (the US is
  the largest source country for both Baidu and Yandex), so results by country describe the
  sample, not real markets.
- Shipping cost, delivery time and tax are absent, so stalls after the shipping
  step can't be explained from this export.

## Running them

1. Create a BigQuery project (the free sandbox is enough) and a dataset named
   `ga4_analysis` in the **US multi-region**, matching the public dataset.
   Cross-region queries fail.
2. Run `_build_1_sessions.sql`, then `_build_2_items.sql`. Each ends with
   verification queries; check those before going further.
3. Run `00` and confirm 360,129 rows and $362,165.
4. Run `01` through `12` in order.

The sandbox allows DDL but not DML, so `CREATE TABLE` works and `UPDATE` does
not. Sandbox tables also expire after 60 days, so re-running the two builds is
routine.

A full scan of the window is roughly 2 GB against a 1 TB monthly free allowance.
