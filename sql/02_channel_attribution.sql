-- 02_channel_attribution.sql  ·  STEP 2 of 12
-- Where does the traffic come from?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: CHANNEL PERFORMANCE ─────────────────────────────────────
-- Sessions, revenue, conversion and order value by channel

WITH totals AS (
    SELECT
        COUNT(*)     AS t_sessions,
        SUM(revenue) AS t_revenue
    FROM `ga4_analysis.sessions`
)
SELECT
    s.channel,
    COUNT(*)                                                            AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_sessions)), 2)            AS pct_of_sessions,
    COUNTIF(s.purchased = 1)                                            AS purchases,
    ROUND(SUM(s.revenue), 2)                                            AS revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(s.revenue), MAX(t.t_revenue)), 2)       AS pct_of_revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNTIF(s.purchased = 1)), 2)     AS aov,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNT(*)), 2)                     AS rev_per_session,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.is_bounce_ga4 = 1), COUNT(*)), 2) AS bounce_pct,
    ROUND(AVG(s.page_views), 2)                                         AS avg_page_views,
    ROUND(AVG(s.total_engagement_msec) / 1000, 1)                       AS avg_engagement_sec,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.reached_view_item = 1), COUNT(*)), 2) AS pct_view_item
FROM `ga4_analysis.sessions` s
CROSS JOIN totals t
GROUP BY s.channel
ORDER BY revenue DESC;

-- RESULT
-- channel          sessions  %sess  purch    revenue  %rev   CVR    AOV   rev/sess  bounce  pages  engage_s
-- Self-Referral      61,375  17.04  1,495  $120,125  33.17  2.44  80.35     1.96   27.42   4.98    111.4
-- Google Organic     96,345  26.75  1,604  $112,902  31.17  1.66  70.39     1.17   25.24   4.45     84.7
-- Referral           22,396   6.22    994   $74,411  20.55  4.44  74.86     3.32   25.05   5.97    132.7
-- Direct             37,839  10.51    315   $24,599   6.79  0.83  78.09     0.65   33.60   4.04     75.0
-- Other              32,790   9.11    197   $13,850   3.82  0.60  70.30     0.42   31.25   3.93     69.7
-- Obfuscated          6,394   1.78    195   $13,119   3.62  3.05  67.28     2.05   44.24   4.29     98.9
-- Google Paid         7,672   2.13     47    $3,147   0.87  0.61  66.96     0.41   32.83   3.80     66.5
-- Unknown            95,318  26.47      1       $12   0.00  0.00  12.00     0.00   45.25   1.51     11.5
-- ALL               360,129 100.00  4,848  $362,165 100.00  1.35  74.70     1.01   32.82   3.75     70.3
-- → Referral converts best (4.44%, $3.32/session). Other (0.60%) and
--   Google Paid (0.61%, 47 orders) convert lowest
-- → No ad cost in GA4 exports, so return on ad spend can't be computed


-- ── QUERY 2: ATTRIBUTED SESSIONS ONLY ────────────────────────────────
-- The same table without Unknown

WITH attributed AS (
    SELECT * FROM `ga4_analysis.sessions` WHERE channel != 'Unknown'
),
totals AS (
    SELECT COUNT(*) AS t_sessions, SUM(revenue) AS t_revenue FROM attributed
)
SELECT
    a.channel,
    COUNT(*)                                                        AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_sessions)), 2)        AS pct_of_attributed,
    COUNTIF(a.purchased = 1)                                        AS purchases,
    ROUND(SUM(a.revenue), 2)                                        AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(a.purchased = 1), COUNT(*)), 2) AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(a.revenue), COUNT(*)), 2)                 AS rev_per_session
FROM attributed a
CROSS JOIN totals t
GROUP BY a.channel
ORDER BY revenue DESC;

-- RESULT
-- Base: 264,811 sessions, $362,153, 4,847 purchases, 1.83% CVR
--
-- channel          sessions  %attrib  purch    revenue   CVR   rev/sess
-- Self-Referral      61,375    23.18  1,495  $120,125  2.44      1.96
-- Google Organic     96,345    36.38  1,604  $112,902  1.66      1.17
-- Referral           22,396     8.46    994   $74,411  4.44      3.32
-- Direct             37,839    14.29    315   $24,599  0.83      0.65
-- Other              32,790    12.38    197   $13,850  0.60      0.42
-- Obfuscated          6,394     2.41    195   $13,119  3.05      2.05
-- Google Paid         7,672     2.90     47    $3,147  0.61      0.41
-- → Conversion on attributed sessions is 1.83% vs 1.35% overall; channel
--   rates don't change


-- ── QUERY 3: SOURCE AND MEDIUM BEHIND EACH CHANNEL ───────────────────
-- What is each channel label made of?

SELECT
    channel,
    IFNULL(session_source, '(null)') AS session_source,
    IFNULL(session_medium, '(null)') AS session_medium,
    COUNT(*)                         AS sessions,
    COUNTIF(purchased = 1)           AS purchases,
    ROUND(SUM(revenue), 2)           AS revenue
FROM `ga4_analysis.sessions`
GROUP BY channel, session_source, session_medium
HAVING COUNT(*) >= 100
ORDER BY channel, sessions DESC;

-- RESULT (rows with 100+ sessions)
-- channel         source                            medium      sessions  purch   revenue
-- Direct          (direct)                          (none)        37,786    306   $23,562
-- Google Organic  google                            organic       95,244  1,580  $111,022
-- Google Organic  shop.googlemerchandisestore.com   organic        1,086     24    $1,880
-- Google Paid     google                            cpc            7,672     47    $3,147
-- Obfuscated      (data deleted)                    (data del.)    6,343    190   $12,871
-- Other           <Other>                           <Other>       25,327    125    $8,726
-- Other           <Other>                           organic        4,845     34    $2,262
-- Other           Partners                          affiliate      1,329      2      $167
-- Other           baidu                             organic          696      0        $0
-- Other           bing                              organic          198      8      $629
-- Other           Newsletter_January_2021           email            106      3       $78
-- Other           <Other>                           (data deleted)   100      3      $183
-- Referral        <Other>                           referral      20,381    978   $73,672
-- Referral        creatoracademy.youtube.com        referral         886      2       $34
-- Referral        perksatwork.com                   referral         226     11      $617
-- Referral        coursera.org                      referral         207      0        $0
-- Referral        l.facebook.com                    referral         111      1       $16
-- Self-Referral   shop.googlemerchandisestore.com   referral      52,397  1,332  $109,218
-- Self-Referral   googlemerchandisestore.com        referral       4,095     95    $7,029
-- Self-Referral   analytics.google.com              referral       3,412      1        $0
-- Self-Referral   sites.google.com                  referral         417     28    $1,774
-- Self-Referral   support.google.com                referral         360      2      $122
-- Self-Referral   mail.google.com                   referral         156     22      $993
-- Self-Referral   googleads.g.doubleclick.net       referral         122      0        $0
-- Unknown         (null)                            (null)        94,553      1       $12
-- Unknown         (null)                            organic          756      0        $0
-- → 92.04% of Self-Referral is the store's own two web addresses: $116,247,
--   32.1% of revenue
-- → The export can't show why; a common cause is addresses not set up as
--   one site