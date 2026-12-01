-- 00_data_quality_checks.sql  ·  STEP 0 of 12
-- Can the tables be trusted?
-- Source: ga4_analysis.sessions, ga4_analysis.items, raw export

-- ── QUERY 1: GRAIN AND VOLUME CHECK ──────────────────────────────────
-- One row per session? Any bad values?

SELECT
    COUNT(*)                            AS total_rows,
    COUNT(DISTINCT session_id)          AS distinct_sessions,
    COUNT(DISTINCT user_pseudo_id)      AS distinct_users,
    MIN(session_date)                   AS first_date,
    MAX(session_date)                   AS last_date,
    COUNTIF(session_id IS NULL)         AS null_session_ids,
    COUNTIF(revenue < 0)                AS negative_revenue_rows,
    COUNTIF(purchased = 1 AND revenue = 0) AS purchases_with_zero_revenue
FROM `ga4_analysis.sessions`;

-- RESULT
-- total_rows          360,129
-- distinct_sessions   360,129
-- distinct_users      270,154
-- first_date       2020-11-01
-- last_date        2021-01-31
--
-- null_session_ids                    0
-- negative_revenue_rows               0
-- purchases_with_zero_revenue       402

-- → Grain holds. 402 orders carry $0 revenue; 400 of them have only
--   placeholder item rows


-- ── QUERY 2: REVENUE RECONCILIATION ──────────────────────────────────
-- Do session revenue and item revenue agree?

SELECT
    (SELECT ROUND(SUM(revenue), 2)      FROM `ga4_analysis.sessions`) AS session_revenue,
    (SELECT ROUND(SUM(item_revenue), 2) FROM `ga4_analysis.items`)    AS item_revenue,
    (SELECT ROUND(SUM(revenue), 2)      FROM `ga4_analysis.sessions`)
      - (SELECT ROUND(SUM(item_revenue), 2) FROM `ga4_analysis.items`) AS difference,
    (SELECT COUNTIF(purchased = 1)              FROM `ga4_analysis.sessions`) AS purchasing_sessions,
    (SELECT COUNT(DISTINCT session_id)          FROM `ga4_analysis.items`)    AS sessions_in_items;

-- RESULT
-- session_revenue     $362,165
-- item_revenue        $362,110
-- difference               $55   (0.015%)
-- purchasing_sessions     4,848
-- sessions_in_items       4,846
-- → They agree to $55. 2 orders have no items, so product analysis covers
--   4,846 of 4,848


-- ── QUERY 3: SESSIONS WITHOUT SESSION_START ──────────────────────────
-- Are sessions missing session_start broken fragments?

SELECT
    session_month,
    COUNT(*)                                                        AS sessions,
    COUNTIF(has_session_start = 0)                                  AS missing_start,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(has_session_start = 0), COUNT(*)), 2) AS pct_missing,
    ROUND(AVG(IF(has_session_start = 0, total_events, NULL)), 2)    AS avg_events_when_missing,
    ROUND(AVG(IF(has_session_start = 1, total_events, NULL)), 2)    AS avg_events_when_present,
    COUNTIF(has_session_start = 0 AND purchased = 1)                AS purchases_when_missing
FROM `ga4_analysis.sessions`
GROUP BY session_month
ORDER BY session_month;

-- RESULT
-- month     sessions  missing  pct   events (missing)  events (present)  purchases
-- 2020-11    108,401    1,851  1.71             15.84             13.55         60
-- 2020-12    133,351    1,558  1.17             12.63             12.09         20
-- 2021-01    118,377    1,863  1.57             10.72             10.21         23
-- → No: they carry more events and convert at 1.95% (103 orders), so they
--   are kept


-- ── QUERY 4: PROFILE OF UNATTRIBUTED SESSIONS ────────────────────────
-- How do sessions with no source behave?

SELECT
    IF(channel = 'Unknown', 'Unattributed', 'Attributed')            AS attribution_status,
    COUNT(*)                                                         AS sessions,
    ROUND(AVG(total_events), 2)                                      AS avg_events,
    ROUND(AVG(page_views), 2)                                        AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                      AS avg_engagement_sec,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)      AS bounce_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_view_item = 1), COUNT(*)), 2)  AS pct_view_item,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_cart = 1), COUNT(*)), 2)       AS pct_add_to_cart,
    COUNTIF(purchased = 1)                                           AS purchases,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 3)    AS cvr_pct,
    ROUND(SUM(revenue), 2)                                           AS revenue
FROM `ga4_analysis.sessions`
GROUP BY attribution_status
ORDER BY attribution_status;

-- RESULT
--                    Unattributed      Attributed
-- sessions                 95,318         264,811
-- avg_page_views             1.51            4.55
-- avg_engagement_sec         11.5            91.5
-- pct_view_item              6.76           26.65
-- purchases                     1           4,847
-- revenue                     $12        $362,153
-- bounce_pct                45.25           28.35
-- → Near-empty: 1.51 page views, 11.5 sec, 1 order. Channels are compared
--   on attributed sessions


-- ── QUERY 5: EVENT INVENTORY (RAW TABLE) ─────────────────────────────
-- Which events exist and which carry a source?

SELECT
    event_name,
    COUNT(*)                                            AS events,
    COUNT(DISTINCT CONCAT(user_pseudo_id, '-',
        CAST((SELECT value.int_value FROM UNNEST(event_params)
              WHERE key = 'ga_session_id') AS STRING)))  AS sessions,
    ROUND(100 * SAFE_DIVIDE(
        COUNTIF((SELECT value.string_value FROM UNNEST(event_params)
                 WHERE key = 'source') IS NOT NULL),
        COUNT(*)), 1)                                    AS pct_with_source
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY event_name
ORDER BY events DESC;

-- RESULT
-- event_name            events      sessions   pct_source
-- page_view          1,350,428      333,683      35.5
-- user_engagement    1,058,721      275,517      57.9
-- scroll               493,072      174,140      42.4
-- view_item            386,068       77,020      14.4
-- session_start        354,970      354,857       0.0
-- first_visit          257,462      257,400       0.0
-- view_promotion       190,104      128,447      15.6
-- add_to_cart           58,543       15,188       5.4
-- begin_checkout        38,757       11,106      60.8
-- select_item           31,007       15,828      28.9
-- view_search_results   26,172       15,719       1.4
-- add_shipping_info     19,722       11,105       4.0
-- add_payment_info      13,899        6,815       0.1
-- select_promotion       9,450        8,499       3.7
-- purchase               5,692        4,848      41.6
-- click                  1,446        1,239      65.2
-- view_item_list            71           59       5.6
-- Total events: 4,295,584 across 17 types
-- → session_start has no source, so channel uses the first non-null source
--   in the session


-- ── QUERY 6: REVENUE BY DAY, 20-31 JAN ───────────────────────────────
-- When do the $0-revenue orders appear?

SELECT
    session_date,
    COUNTIF(purchased = 1)                                          AS purchases,
    ROUND(SUM(revenue), 2)                                          AS revenue,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)     AS aov,
    COUNTIF(purchased = 1 AND revenue = 0)                          AS orders_with_zero_revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1 AND revenue = 0),
        COUNTIF(purchased = 1)), 2)                                 AS pct_orders_zero_revenue
FROM `ga4_analysis.sessions`
WHERE session_date >= '2021-01-20'
GROUP BY session_date
ORDER BY session_date;

-- RESULT
-- date         purchases   revenue      AOV
-- 2021-01-20          95   $6,809    71.67
-- 2021-01-21          50   $4,225    84.50
-- 2021-01-22          89   $5,621    63.16
-- 2021-01-23          41   $2,600    63.41
-- 2021-01-24          35   $2,732    78.06
-- 2021-01-25          58   $3,027    52.19
-- 2021-01-26          49   $1,217    24.84
-- 2021-01-27          51     $457     8.96
-- 2021-01-28          55     $128     2.33
-- 2021-01-29          53     $190     3.58
-- 2021-01-30          26     $159     6.12
-- 2021-01-31          18       $0     0.00
-- → From 26 Jan orders continue but revenue is missing: 252 orders carry
--   $2,151 vs ~$16,100
-- → expected. January is short by about $14,000-$15,300. Conversion is
--   unaffected


-- ── QUERY 7: HOW SESSION_ENGAGED IS STORED ───────────────────────────
-- Is the engagement flag always stored as text?

SELECT
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', event_date))          AS month,
    COUNT(*)                                                        AS events,
    COUNTIF((SELECT value.string_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') IS NOT NULL)            AS with_string_value,
    COUNTIF((SELECT value.int_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') IS NOT NULL)            AS with_int_value,
    COUNTIF((SELECT value.int_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') = 1)                    AS int_value_is_1,
    COUNTIF((SELECT value.string_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') IS NULL
        AND (SELECT value.int_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') IS NOT NULL)            AS int_only_events
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY month
ORDER BY month;

-- RESULT
-- month     events      with_string   with_int   int as % of events
-- 2020-11   1,472,712    1,294,236     88,966          6.04
-- 2020-12   1,612,725    1,384,044    115,423          7.16
-- 2021-01   1,210,147    1,004,641    109,002          9.01
-- → No: 6-9% of events store it as an integer, which the build ignores


-- ── QUERY 8: FUNNEL EVENTS BY DAY ────────────────────────────────────
-- Is every funnel event recorded every day?

SELECT
    session_date,
    COUNTIF(reached_view_item = 1)  AS view_sessions,
    COUNTIF(reached_cart = 1)       AS cart_sessions,
    COUNTIF(reached_checkout = 1)   AS checkout_sessions,
    COUNTIF(purchased = 1)          AS purchases,
    ROUND(SAFE_DIVIDE(COUNTIF(reached_cart = 1),
        COUNTIF(reached_checkout = 1)), 2)  AS cart_per_checkout
FROM `ga4_analysis.sessions`
GROUP BY session_date
ORDER BY session_date;

-- RESULT (92 rows — excerpts)
-- date         view   cart   checkout   purchases   cart/checkout
-- 2020-11-01    537      1         95          13            0.01
-- 2020-11-02    821      0        130          40            0.00
--   ... cart_sessions = 0 on every day 2-15 Nov and 21-24 Nov (18 days)
-- 2020-11-16    875     35        165          67            0.21
-- 2020-11-17  1,078    247        200          85            1.24
-- 2020-11-18  1,028    207        159          50            1.30
-- 2020-11-19  1,063     39        127          47            0.31
-- 2020-11-20  1,094      3        161          62            0.02
-- 2020-11-25  1,189     80        225          85            0.36
-- 2020-11-26    896    287        191          56            1.50
--   ... from 26 Nov cart/checkout is 1.38 (22 Jan) to 3.37 (4 Jan)
-- View, checkout and purchases are above zero on all 92 days
--
-- Month totals    cart   checkout
-- 2020-11        2,202      4,586
-- 2020-12        8,449      4,362
-- 2021-01        4,537      2,158
-- → add_to_cart is zero on 18 days and too low on 5 more, all before 26 Nov
-- → 26 Nov-31 Jan is the clean window for anything using add_to_cart