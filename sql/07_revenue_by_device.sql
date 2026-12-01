-- 07_revenue_by_device.sql  ·  STEP 7 of 12
-- Does device explain anything?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: DEVICE PERFORMANCE ──────────────────────────────────────
-- Revenue, conversion and order value by device

WITH totals AS (
    SELECT COUNT(*) AS t_sessions, SUM(revenue) AS t_revenue
    FROM `ga4_analysis.sessions`
)
SELECT
    s.device_category,
    COUNT(*)                                                            AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_sessions)), 2)            AS pct_of_sessions,
    COUNTIF(s.purchased = 1)                                            AS purchases,
    ROUND(SUM(s.revenue), 2)                                            AS revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(s.revenue), MAX(t.t_revenue)), 2)       AS pct_of_revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNTIF(s.purchased = 1)), 2)     AS aov,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNT(*)), 2)                     AS rev_per_session,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.reached_cart = 1), COUNT(*)), 2)  AS pct_reached_cart,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.channel != 'Unknown'), COUNT(*)), 2) AS channel_coverage_pct
FROM `ga4_analysis.sessions` s
CROSS JOIN totals t
GROUP BY s.device_category
ORDER BY sessions DESC;

-- RESULT
-- device    sessions  %sess  purch   revenue   %rev   CVR    AOV  rev/sess  %cart  coverage
-- desktop    208,942  58.02  2,749  $208,815  57.66  1.32  75.96      1.00   4.21     73.51
-- mobile     143,185  39.76  1,995  $146,768  40.53  1.39  73.57      1.03   4.24     73.56
-- tablet       8,002   2.22    104    $6,582   1.82  1.30  63.29      0.82   4.01     73.49
-- → Conversion differs by 0.09 points; only tablet order value is lower
--   ($63.29, 104 orders)


-- ── QUERY 2: DEVICE WITHIN EACH CHANNEL ──────────────────────────────
-- Does device matter inside a channel?

SELECT
    channel,
    device_category,
    COUNT(*)                                                          AS sessions,
    COUNTIF(purchased = 1)                                            AS purchases,
    ROUND(SUM(revenue), 2)                                            AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)       AS aov,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2) AS bounce_ga4_pct
FROM `ga4_analysis.sessions`
WHERE channel != 'Unknown'
GROUP BY channel, device_category
HAVING COUNT(*) >= 1000
ORDER BY channel, sessions DESC;

-- RESULT (pairs with 1,000+ sessions)
-- channel         device    sessions  purch   revenue   CVR    AOV  bounce
-- Direct          desktop     22,110    183   $15,051  0.83  82.25   33.77
-- Direct          mobile      14,909    126    $9,054  0.85  71.86   33.36
-- Google Organic  desktop     55,875    906   $62,962  1.62  69.49   25.22
-- Google Organic  mobile      38,326    670   $48,034  1.75  71.69   25.22
-- Google Organic  tablet       2,144     28    $1,906  1.31  68.07   25.93
-- Google Paid     desktop      4,494     32    $2,287  0.71  71.47   31.73
-- Google Paid     mobile       2,997     14      $723  0.47  51.64   34.53
-- Obfuscated      desktop      3,743    122    $8,596  3.26  70.46   43.47
-- Obfuscated      mobile       2,517     67    $4,150  2.66  61.94   45.61
-- Other           desktop     19,003    116    $8,175  0.61  70.47   30.87
-- Other           mobile      13,029     74    $5,478  0.57  74.03   31.70
-- Referral        desktop     12,893    552   $43,788  4.28  79.33   25.15
-- Referral        mobile       9,004    419   $29,212  4.65  69.72   24.74
-- Self-Referral   desktop     35,485    837   $67,944  2.36  81.18   27.49
-- Self-Referral   mobile      24,545    625   $50,117  2.55  80.19   27.32
-- Self-Referral   tablet       1,345     33    $2,064  2.45  62.55   27.29
-- → No consistent pattern: mobile converts higher in 4 of 7 channels


-- ── QUERY 3: DEVICE MIX BY MONTH ─────────────────────────────────────
-- Did device mix change in January?

SELECT
    session_month,
    device_category,
    COUNT(*)                                                        AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*),
        SUM(COUNT(*)) OVER (PARTITION BY session_month)), 2)        AS pct_of_month,
    COUNTIF(purchased = 1)                                          AS purchases,
    ROUND(SUM(revenue), 2)                                          AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)   AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)     AS aov
FROM `ga4_analysis.sessions`
GROUP BY session_month, device_category
ORDER BY session_month, sessions DESC;

-- RESULT
-- month     device    sessions  %month  purch   revenue   CVR    AOV
-- 2020-11   desktop     62,820   57.95    910   $79,319  1.45  87.16
-- 2020-11   mobile      43,201   39.85    676   $62,087  1.56  91.84
-- 2020-11   tablet       2,380    2.20     32    $2,884  1.34  90.13
-- 2020-12   desktop     77,476   58.10  1,222   $97,722  1.58  79.97
-- 2020-12   mobile      52,896   39.67    850   $60,450  1.61  71.12
-- 2020-12   tablet       2,979    2.23     43    $2,353  1.44  54.72
-- 2021-01   desktop     68,646   57.99    617   $31,774  0.90  51.50
-- 2021-01   mobile      47,088   39.78    469   $24,231  1.00  51.67
-- 2021-01   tablet       2,643    2.23     29    $1,345  1.10  46.38
-- → No: mix is fixed to within 0.2 points. Device explains almost nothing