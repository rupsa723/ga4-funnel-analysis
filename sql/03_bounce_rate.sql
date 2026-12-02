-- 03_bounce_rate.sql  ·  STEP 3 of 12
-- Does the traffic engage, and can bounce be trusted?
-- Source: ga4_analysis.sessions, raw export

-- ── QUERY 1: BOUNCE, THREE DEFINITIONS ───────────────────────────────
-- Site bounce under GA4, page-view and 10-second definitions

SELECT
    COUNT(*)                                                              AS total_sessions,
    COUNTIF(is_bounce_ga4 = 1)                                            AS bounced_ga4,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)     AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_pageview = 1), COUNT(*)), 2) AS bounce_pageview_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2)   AS bounce_10sec_pct,
    ROUND(AVG(page_views), 2)                                             AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                           AS avg_engagement_sec
FROM `ga4_analysis.sessions`;

-- RESULT
-- total_sessions        360,129
-- bounced_ga4           118,197
-- bounce_ga4_pct          32.82
-- bounce_pageview_pct     14.75
-- bounce_10sec_pct        53.58
-- avg_page_views           3.75
-- avg_engagement_sec       70.3
-- → The three span 39 points (14.75% to 53.58%), so always state the
--   definition


-- ── QUERY 2: BOUNCE BY DEVICE ────────────────────────────────────────
-- Does device change bounce?

SELECT
    device_category,
    COUNT(*)                                                               AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)      AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_pageview = 1), COUNT(*)), 2) AS bounce_pageview_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2)    AS bounce_10sec_pct,
    ROUND(AVG(page_views), 2)                                              AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                            AS avg_engagement_sec
FROM `ga4_analysis.sessions`
GROUP BY device_category
ORDER BY sessions DESC;

-- RESULT
-- device    sessions   ga4    pageview   10sec   pages   engage_s
-- desktop    208,942  32.81     14.80    53.68    3.76      69.8
-- mobile     143,185  32.83     14.67    53.44    3.74      71.4
-- tablet       8,002  33.07     14.95    53.60    3.67      65.3
-- → No: at most 0.28 points apart on any definition


-- ── QUERY 3: BOUNCE BY COUNTRY ───────────────────────────────────────
-- Does country change bounce?

SELECT
    country,
    COUNT(*)                                                               AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)      AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2)    AS bounce_10sec_pct,
    ROUND(AVG(page_views), 2)                                              AS avg_page_views,
    COUNTIF(purchased = 1)                                                 AS purchases,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)          AS cvr_pct,
    ROUND(SUM(revenue), 2)                                                 AS revenue
FROM `ga4_analysis.sessions`
WHERE country IS NOT NULL
GROUP BY country
HAVING COUNT(*) >= 50
ORDER BY sessions DESC
LIMIT 25;

-- RESULT (top 25 by sessions)
-- country          sessions   ga4    10sec   pages   purch   CVR    revenue
-- United States     158,155  32.90   53.67    3.81   2,117  1.34  $160,573
-- India              33,769  32.81   53.61    3.64     449  1.33   $34,986
-- Canada             26,824  32.27   52.58    3.78     390  1.45   $32,799
-- United Kingdom     11,327  32.65   53.79    3.72     151  1.33   $11,458
-- France              7,162  33.54   54.19    3.60     102  1.42    $6,650
-- Spain               6,667  32.10   53.26    3.84      99  1.48    $7,681
-- Germany             6,393  33.33   54.62    3.53      81  1.27    $5,288
-- China               6,258  32.93   53.58    3.85      80  1.28    $6,623
-- Taiwan              6,057  32.71   54.14    3.76      80  1.32    $4,238
-- Italy               4,998  32.21   52.84    3.85      55  1.10    $4,967
-- Singapore           4,741  33.45   54.23    3.78      55  1.16    $3,824
-- Japan               4,732  32.57   53.38    3.78      76  1.61    $5,752
-- South Korea         4,523  32.79   54.41    3.58      52  1.15    $3,543
-- Netherlands         4,073  32.65   53.62    3.89      61  1.50    $3,991
-- Turkey              3,646  32.04   52.77    3.89      54  1.48    $5,345
-- Brazil              3,596  31.70   53.75    3.68      55  1.53    $4,177
-- Australia           3,341  33.91   54.50    3.66      46  1.38    $4,378
-- Indonesia           3,244  33.08   54.50    3.42      26  0.80    $2,124
-- Poland              3,142  31.25   52.20    3.70      50  1.59    $2,989
-- Mexico              3,031  32.43   52.13    4.05      42  1.39    $3,211
-- (not set)           2,882  33.73   53.78    3.52      34  1.18    $1,565
-- Russia              2,336  33.60   53.30    3.86      40  1.71    $2,378
-- Hong Kong           2,208  32.20   52.54    3.73      33  1.49    $1,995
-- Ireland             2,147  32.51   53.14    3.96      32  1.49    $2,483
-- Sweden              1,966  32.60   51.42    3.69      23  1.17    $1,256
-- → Flat (31.25-33.91%), but country may not be reliable in this sample (12
--   QUERY 4)


-- ── QUERY 4: BOUNCE BY MONTH ─────────────────────────────────────────
-- Is the metric stable across the window?

SELECT
    session_month,
    COUNT(*)                                                               AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)      AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_pageview = 1), COUNT(*)), 2) AS bounce_pageview_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2)    AS bounce_10sec_pct,
    ROUND(AVG(page_views), 2)                                              AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                            AS avg_engagement_sec,
    ROUND(AVG(engagement_events), 2)                                       AS avg_engagement_events
FROM `ga4_analysis.sessions`
GROUP BY session_month
ORDER BY session_month;

-- RESULT
-- month     sessions    ga4   pageview   10sec   pages   engage_s   engage_events
-- 2020-11    108,401  42.55     19.04    48.13    4.19       87.8            3.76
-- 2020-12    133,351  45.84     20.43    53.68    3.58       74.6            3.01
-- 2021-01    118,377   9.25      4.42    58.47    3.54       49.5            2.11
-- → No: GA4 bounce drops to 9.25% in January while 10-second bounce rises


-- ── QUERY 5: SESSION_ENGAGED IN THE RAW TABLE ────────────────────────
-- What changed underneath?

SELECT
    FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', event_date))              AS month,
    COUNT(*)                                                            AS events,
    COUNTIF((SELECT value.string_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') IS NOT NULL)                AS with_string_value,
    COUNTIF((SELECT value.int_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') IS NOT NULL)                AS with_int_value,
    COUNTIF((SELECT value.string_value FROM UNNEST(event_params)
             WHERE key = 'session_engaged') = '1')                      AS string_value_is_1,
    ROUND(100 * SAFE_DIVIDE(
        COUNTIF((SELECT value.string_value FROM UNNEST(event_params)
                 WHERE key = 'session_engaged') IS NOT NULL),
        COUNT(*)), 2)                                                   AS pct_string_coverage
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY month
ORDER BY month;

-- RESULT
-- month       events    with_string   with_int   flag='1'   coverage
-- 2020-11  1,472,712      1,294,236     88,966  1,081,400      87.88
-- 2020-12  1,612,725      1,384,044    115,423  1,141,570      85.82
-- 2021-01  1,210,147      1,004,641    109,002    887,280      83.02
-- → Flagged events barely move, yet the engaged share of sessions jumps
--   from about 50% to about 90% (QUERY 6a): a tracking change


-- ── QUERY 6: WHEN THE ENGAGED FLAG CHANGES ───────────────────────────
-- Find the day, then split bounce at that day by channel

-- 6a. Daily engaged share
SELECT
    session_date,
    COUNT(*)                                                        AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_engaged = 1), COUNT(*)), 2)  AS engaged_pct
FROM `ga4_analysis.sessions`
GROUP BY session_date
ORDER BY session_date;

-- 6b. Bounce before and after 29 December
SELECT
    IF(session_date < '2020-12-29', '1 Nov - 28 Dec', '29 Dec - 31 Jan')  AS period,
    channel,
    COUNT(*)                                                               AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)      AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2)    AS bounce_10sec_pct
FROM `ga4_analysis.sessions`
GROUP BY ROLLUP (
    IF(session_date < '2020-12-29', '1 Nov - 28 Dec', '29 Dec - 31 Jan'),
    channel)
ORDER BY period, sessions DESC;

-- RESULT
-- 6a  engaged_pct: 40.95-59.80 every day to 28 Dec (59.15 on 28 Dec),
--     87.95-91.54 every day from 29 Dec (87.95 on 29 Dec)
--
-- 6b  period            channel          sessions   GA4 bounce   10-sec bounce
--     (all)             (all)             360,129        32.82           53.58
--     1 Nov - 28 Dec    (all)             232,485        45.73           50.89
--     1 Nov - 28 Dec    Google Organic     59,109        38.15           42.60
--     1 Nov - 28 Dec    Unknown            54,796        70.58           77.70
--     1 Nov - 28 Dec    Self-Referral      42,205        31.70           36.67
--     1 Nov - 28 Dec    Direct             27,745        43.29           47.64
--     1 Nov - 28 Dec    Other              23,106        42.08           46.62
--     1 Nov - 28 Dec    Referral           15,297        34.08           37.83
--     1 Nov - 28 Dec    Google Paid         5,671        42.81           47.05
--     1 Nov - 28 Dec    Obfuscated          4,556        51.25           57.59
--     29 Dec - 31 Jan   (all)             127,644         9.31           58.49
--     29 Dec - 31 Jan   Unknown            40,522        11.00           78.38
--     29 Dec - 31 Jan   Google Organic     37,236         4.74           53.63
--     29 Dec - 31 Jan   Self-Referral      19,170        17.98           39.58
--     29 Dec - 31 Jan   Direct             10,094         6.95           51.51
--     29 Dec - 31 Jan   Other               9,684         5.43           52.93
--     29 Dec - 31 Jan   Referral            7,099         5.61           41.20
--     29 Dec - 31 Jan   Google Paid         2,001         4.55           52.47
--     29 Dec - 31 Jan   Obfuscated          1,838        26.88           56.58
-- → The change is on 29 Dec: GA4 bounce 45.73% before, 9.31% after, while
--   10-second bounce rises (50.89% to 58.49%)
-- → The GA4 drop hit channels unevenly. On the 10-second definition
--   Self-Referral and Referral are lowest in both periods