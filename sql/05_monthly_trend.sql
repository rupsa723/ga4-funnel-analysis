-- 05_monthly_trend.sql  ·  STEP 5 of 12
-- How does the picture move across the window?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: MONTHLY OVERVIEW ────────────────────────────────────────
-- Volume, revenue, conversion and order value by month

SELECT
    session_month,
    COUNT(*)                                                              AS sessions,
    COUNTIF(purchased = 1)                                                AS purchases,
    ROUND(SUM(revenue), 2)                                                AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)         AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)           AS aov,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2)                         AS rev_per_session,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)     AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(channel != 'Unknown'), COUNT(*)), 2)  AS channel_coverage_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(user_type = 'New'), COUNT(*)), 2)     AS pct_new,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_cart = 1), COUNT(*)), 2)      AS pct_reached_cart,
    COUNTIF(has_session_start = 0)                                        AS sessions_without_start,
    MIN(session_date)                                                     AS first_date,
    MAX(session_date)                                                     AS last_date
FROM `ga4_analysis.sessions`
GROUP BY session_month
ORDER BY session_month;

-- RESULT
-- month    sessions  purch    revenue   CVR    AOV  rev/sess  bounce  cover  %new  %cart  no_start
-- 2020-11   108,401  1,618  $144,290  1.49  89.18      1.33   42.55  78.29 66.19   2.03     1,851
-- 2020-12   133,351  2,115  $160,525  1.59  75.90      1.20   45.84  74.23 72.59   6.34     1,558
-- 2021-01   118,377  1,115   $57,350  0.94  51.43      0.48    9.25  68.38 75.06   3.83     1,863
-- → December peaks at $160,525. January revenue and bounce, and November
--   cart reach,
-- → are affected by tracking defects (00 QUERY 6 and 8, 03 QUERY 6)


-- ── QUERY 2: DAILY TREND ─────────────────────────────────────────────
-- Daily figures (excerpts below)

SELECT
    session_date,
    FORMAT_DATE('%a', session_date)                                   AS day_of_week,
    COUNT(*)                                                          AS sessions,
    COUNTIF(purchased = 1)                                            AS purchases,
    ROUND(SUM(revenue), 2)                                            AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)       AS aov
FROM `ga4_analysis.sessions`
GROUP BY session_date
ORDER BY session_date;

-- RESULT (92 rows — excerpts)
-- PEAK TRADING DAYS
-- date          day  sessions  purch   revenue   CVR     AOV
-- 2020-11-24    Tue     4,422     97   $10,097  2.19  104.09
-- 2020-11-27    Fri     3,977     89    $6,439  2.24   72.35   Black Friday
-- 2020-11-30    Mon     4,583    126   $11,944  2.75   94.79   Cyber Monday
-- 2020-12-08    Tue     7,562    107    $8,197  1.41   76.61   traffic peak
-- 2020-12-09    Wed     6,282    133   $10,997  2.12   82.68
-- 2020-12-10    Thu     5,993    130   $10,893  2.17   83.79
-- 2020-12-16    Wed     5,528    115   $10,877  2.08   94.58
--
-- CHRISTMAS DIP
-- 2020-12-24    Thu     2,798     22    $1,192  0.79   54.18
-- 2020-12-25    Fri     2,645     17      $552  0.64   32.47
-- 2020-12-26    Sat     2,676     16      $734  0.60   45.88
--
-- REVENUE COLLECTION FAILURE
-- 2021-01-25    Mon     3,906     58    $3,027  1.48   52.19
-- 2021-01-26    Tue     4,089     49    $1,217  1.20   24.84
-- 2021-01-27    Wed     4,599     51      $457  1.11    8.96
-- 2021-01-28    Thu     4,216     55      $128  1.30    2.33
-- 2021-01-29    Fri     3,791     53      $190  1.40    3.58
-- 2021-01-30    Sat     2,900     26      $159  0.90    6.12
-- 2021-01-31    Sun     2,841     18        $0  0.63    0.00
-- → Cyber Monday is the best day ($11,944, 2.75%). Orders drop to ~36 a day
--   in January vs 68 in December


-- ── QUERY 3: MONTHLY TREND BY CHANNEL ────────────────────────────────
-- Monthly figures by channel

SELECT
    channel,
    session_month,
    COUNT(*)                                                        AS sessions,
    COUNTIF(purchased = 1)                                          AS purchases,
    ROUND(SUM(revenue), 2)                                          AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)   AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)     AS aov,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2)                   AS rev_per_session
FROM `ga4_analysis.sessions`
WHERE channel != 'Unknown'
GROUP BY channel, session_month
ORDER BY channel, session_month;

-- RESULT
-- channel         month    sessions  purch   revenue   CVR    AOV  rev/sess
-- Direct          2020-11    13,253    106    $7,589  0.80  71.59      0.57
-- Direct          2020-12    15,536    146   $13,097  0.94  89.71      0.84
-- Direct          2021-01     9,050     63    $3,913  0.70  62.11      0.43
-- Google Organic  2020-11    26,842    560   $49,735  2.09  88.81      1.85
-- Google Organic  2020-12    34,603    705   $46,816  2.04  66.41      1.35
-- Google Organic  2021-01    34,900    339   $16,351  0.97  48.23      0.47
-- Google Paid     2020-11     2,680     11      $823  0.41  74.82      0.31
-- Google Paid     2020-12     3,200     27    $1,676  0.84  62.07      0.52
-- Google Paid     2021-01     1,792      9      $648  0.50  72.00      0.36
-- Obfuscated      2020-11     2,142     57    $4,085  2.66  71.67      1.91
-- Obfuscated      2020-12     2,569    102    $6,977  3.97  68.40      2.72
-- Obfuscated      2021-01     1,683     36    $2,057  2.14  57.14      1.22
-- Other           2020-11    11,206     79    $6,424  0.70  81.32      0.57
-- Other           2020-12    12,700     74    $5,159  0.58  69.72      0.41
-- Other           2021-01     8,884     44    $2,267  0.50  51.52      0.26
-- Referral        2020-11     7,302    322   $27,867  4.41  86.54      3.82
-- Referral        2020-12     8,469    442   $34,546  5.22  78.16      4.08
-- Referral        2021-01     6,625    230   $11,998  3.47  52.17      1.81
-- Self-Referral   2020-11    21,444    482   $47,755  2.25  99.08      2.23
-- Self-Referral   2020-12    21,915    619   $52,254  2.82  84.42      2.38
-- Self-Referral   2021-01    18,016    394   $20,116  2.19  51.06      1.12
-- → Referral converts best every month. Google Organic conversion halves in
--   January (2.04% -> 0.97%)