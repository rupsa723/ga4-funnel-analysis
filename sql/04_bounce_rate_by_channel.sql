-- 04_bounce_rate_by_channel.sql  ·  STEP 4 of 12
-- Does traffic source explain bounce?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: BOUNCE BY CHANNEL ───────────────────────────────────────
-- Bounce under all three definitions, by channel

SELECT
    channel,
    COUNT(*)                                                               AS sessions,
    COUNTIF(is_bounce_ga4 = 1)                                             AS bounced,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)      AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_pageview = 1), COUNT(*)), 2) AS bounce_pageview_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2)    AS bounce_10sec_pct,
    ROUND(AVG(page_views), 2)                                              AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                            AS avg_engagement_sec,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)          AS cvr_pct
FROM `ga4_analysis.sessions`
GROUP BY channel
ORDER BY sessions DESC;

-- RESULT
-- channel          sessions  bounced    ga4  pageview   10sec  pages  engage_s   CVR
-- Google Organic     96,345   24,317  25.24      9.46   46.86   4.45      84.7  1.66
-- Unknown            95,318   43,131  45.25     28.51   77.99   1.51      11.5  0.00
-- Self-Referral      61,375   16,828  27.42      6.82   37.58   4.98     111.4  2.44
-- Direct             37,839   12,714  33.60     12.80   48.67   4.04      75.0  0.83
-- Other              32,790   10,248  31.25     12.24   48.49   3.93      69.7  0.60
-- Referral           22,396    5,611  25.05      9.44   38.90   5.97     132.7  4.44
-- Google Paid         7,672    2,519  32.83     13.30   48.46   3.80      66.5  0.61
-- Obfuscated          6,394    2,829  44.24     10.12   57.30   4.29      98.9  3.05
-- → Bounce runs 25.05% (Referral) to 44.24% (Obfuscated), 19 points across
--   attributed channels, vs 0.26 across devices (03 QUERY 2)
-- → Pooled GA4 figures mix two tracking periods; before 29 Dec Self-
--   Referral bounces least


-- ── QUERY 2: WHERE BOUNCED SESSIONS COME FROM ────────────────────────
-- Share of all bounced sessions by channel

WITH bounced AS (
    SELECT * FROM `ga4_analysis.sessions` WHERE is_bounce_ga4 = 1
),
totals AS (
    SELECT COUNT(*) AS t_bounced FROM bounced
)
SELECT
    b.channel,
    COUNT(*)                                                    AS bounced_sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_bounced)), 2)     AS pct_of_all_bounces
FROM bounced b
CROSS JOIN totals t
GROUP BY b.channel
ORDER BY bounced_sessions DESC;

-- RESULT
-- Base: 118,197 bounced sessions, 32.82% of 360,129
--
-- channel          bounced_sessions   % of all bounces
-- Unknown                    43,131              36.49
-- Google Organic             24,317              20.57
-- Self-Referral              16,828              14.24
-- Direct                     12,714              10.76
-- Other                      10,248               8.67
-- Referral                    5,611               4.75
-- Obfuscated                  2,829               2.39
-- Google Paid                 2,519               2.13
-- → 63.51% of bounced sessions carry a channel; Google Organic is second
--   largest by volume


-- ── QUERY 3: CHANNEL BY NEW VS RETURNING ─────────────────────────────
-- Is the returning-bounce gap caused by Unknown sessions?

SELECT
    user_type,
    channel,
    COUNT(*)                                                          AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2) AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(AVG(page_views), 2)                                         AS avg_page_views,
    ROUND(SUM(revenue), 2)                                            AS revenue
FROM `ga4_analysis.sessions`
GROUP BY user_type, channel
ORDER BY user_type, sessions DESC;

-- RESULT
-- user_type  channel          sessions   bounce    CVR   pages    revenue
-- New        Google Organic     76,063    24.08   1.14    4.22    $57,363
-- New        Unknown            73,731    41.24   0.00    1.62        $12
-- New        Direct             31,480    31.52   0.43    4.03     $9,167
-- New        Other              29,621    30.29   0.34    3.89     $6,622
-- New        Self-Referral      24,019     9.01   0.62    5.32     $8,330
-- New        Referral           15,228    25.94   2.97    5.24    $33,959
-- New        Google Paid         7,236    32.21   0.46    3.75     $2,348
-- New        Obfuscated             22    27.27   0.00    4.27         $0
-- Returning  Self-Referral      37,356    39.25   3.60    4.76   $111,795
-- Returning  Unknown            21,587    58.93   0.00    1.14         $0
-- Returning  Google Organic     20,282    29.59   3.64    5.33    $55,539
-- Returning  Referral            7,168    23.17   7.56    7.52    $40,452
-- Returning  Obfuscated          6,372    44.30   3.06    4.29    $13,119
-- Returning  Direct              6,359    43.87   2.83    4.09    $15,432
-- Returning  Other               3,169    40.23   3.03    4.28     $7,228
-- Returning  Google Paid           436    43.12   3.21    4.48       $799
-- → No: with Unknown excluded, returning sessions still bounce more
--   (36.23% vs 24.86%, 08 QUERY 2). Returning Self-Referral bounces 39%
--   and converts 3.6%