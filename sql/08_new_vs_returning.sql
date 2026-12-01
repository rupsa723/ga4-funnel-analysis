-- 08_new_vs_returning.sql  ·  STEP 8 of 12
-- Does visit history explain anything?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: NEW VS RETURNING ────────────────────────────────────────
-- Compare new and returning sessions (New = first_visit fired)

WITH totals AS (
    SELECT COUNT(*) AS t_sessions, SUM(revenue) AS t_revenue
    FROM `ga4_analysis.sessions`
)
SELECT
    s.user_type,
    COUNT(*)                                                            AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_sessions)), 2)            AS pct_of_sessions,
    COUNTIF(s.purchased = 1)                                            AS purchases,
    ROUND(SUM(s.revenue), 2)                                            AS revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(s.revenue), MAX(t.t_revenue)), 2)       AS pct_of_revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNTIF(s.purchased = 1)), 2)     AS aov,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNT(*)), 2)                     AS rev_per_session,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.is_bounce_ga4 = 1), COUNT(*)), 2) AS bounce_ga4_pct,
    ROUND(AVG(s.page_views), 2)                                         AS avg_page_views,
    ROUND(AVG(s.total_engagement_msec) / 1000, 1)                       AS avg_engagement_sec,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.reached_view_item = 1), COUNT(*)), 2) AS pct_view_item,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.reached_checkout = 1), COUNT(*)), 2)  AS pct_checkout,
    COUNT(DISTINCT s.user_pseudo_id)                                    AS distinct_users,
    ROUND(SAFE_DIVIDE(COUNT(*), COUNT(DISTINCT s.user_pseudo_id)), 2)   AS sessions_per_user
FROM `ga4_analysis.sessions` s
CROSS JOIN totals t
GROUP BY s.user_type
ORDER BY sessions DESC;

-- RESULT
--                        New       Returning
-- sessions           257,400         102,729
-- pct_of_sessions      71.47           28.53
-- purchases            1,736           3,112
-- revenue           $117,801        $244,364
-- pct_of_revenue       32.53           67.47
-- cvr_pct               0.67            3.03
-- aov                 $67.86          $78.52
-- rev_per_session      $0.46           $2.38
-- bounce_ga4_pct       29.55           41.00
-- avg_page_views        3.56            4.22
-- avg_engagement_sec    60.0            96.2
-- pct_view_item        19.80           25.36
-- pct_checkout          2.27            5.13
-- distinct_users     257,314          54,652
-- sessions_per_user     1.00            1.88
-- → Returning: 28.53% of sessions, 67.47% of revenue, 3.03% vs 0.67%
--   conversion


-- ── QUERY 2: ATTRIBUTED SESSIONS ONLY ────────────────────────────────
-- Does returning still bounce more without Unknown?

SELECT
    user_type,
    COUNT(*)                                                            AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2)   AS bounce_ga4_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_10sec = 1), COUNT(*)), 2) AS bounce_10sec_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)       AS cvr_pct,
    ROUND(AVG(page_views), 2)                                           AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                         AS avg_engagement_sec,
    ROUND(SUM(revenue), 2)                                              AS revenue
FROM `ga4_analysis.sessions`
WHERE channel != 'Unknown'
GROUP BY user_type
ORDER BY sessions DESC;

-- RESULT
--                        New       Returning
-- sessions           183,669          81,142
-- bounce_ga4_pct       24.86           36.23
-- bounce_10sec_pct     43.12           48.59
-- cvr_pct               0.94            3.84
-- avg_page_views        4.34            5.04
-- avg_engagement_sec    79.8           118.1
-- revenue           $117,789        $244,364
--
-- BEFORE THE 29 DEC TRACKING CHANGE (add AND session_date < '2020-12-29')
--                        New       Returning
-- sessions           120,619          57,070
-- bounce_ga4_pct       36.57           41.23
-- bounce_10sec_pct     40.46           47.17
-- cvr_pct               1.07            4.16
-- avg_page_views        4.54            5.10
-- avg_engagement_sec    90.7           128.1
-- revenue            $95,104        $204,132
-- → Yes, returning sessions bounce more on both definitions. Before 29 Dec
--   the GA4 gap is 4.7 points (41.23% vs 36.57%), not the pooled 11.4


-- ── QUERY 3: VALUE BY SESSION COUNT ──────────────────────────────────
-- Users grouped by how many sessions they had

WITH user_sessions AS (
    SELECT
        user_pseudo_id,
        COUNT(*)                AS session_count,
        SUM(revenue)            AS user_revenue,
        COUNTIF(purchased = 1)  AS user_purchases
    FROM `ga4_analysis.sessions`
    GROUP BY user_pseudo_id
)
SELECT
    CASE
        WHEN session_count = 1               THEN '1 session'
        WHEN session_count = 2               THEN '2 sessions'
        WHEN session_count BETWEEN 3 AND 5   THEN '3-5 sessions'
        WHEN session_count BETWEEN 6 AND 10  THEN '6-10 sessions'
        ELSE '11+ sessions'
    END                                                AS session_band,
    COUNT(*)                                           AS users,
    SUM(session_count)                                 AS sessions,
    SUM(user_purchases)                                AS purchases,
    ROUND(SUM(user_revenue), 2)                        AS revenue,
    ROUND(SAFE_DIVIDE(SUM(user_revenue), COUNT(*)), 2) AS revenue_per_user,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(user_purchases > 0), COUNT(*)), 2) AS pct_users_who_bought
FROM user_sessions
GROUP BY session_band
ORDER BY MIN(session_count);

-- RESULT
-- band            users   sessions   purch    revenue  rev/user  % bought
-- 1 session     222,790    222,790   1,078    $64,364     $0.29      0.48
-- 2 sessions     29,536     59,072     938    $63,840     $2.16      3.10
-- 3-5 sessions   14,247     50,768   1,696   $130,562     $9.16     10.75
-- 6-10 sessions   3,226     23,446   1,000    $89,588    $27.77     24.46
-- 11+ sessions      355      4,053     136    $13,811    $38.90     29.30
-- TOTAL         270,154    360,129   4,848   $362,165     $1.34      1.64
--   (TOTAL is computed separately: 4,419 of 270,154 users bought)
-- → Buying rises from 0.48% (1 session) to 3.10% (2). Users with 2+
--   sessions: 17.5% of users,
-- → 82.2% of revenue. This is an association, not proof that returning
--   causes buying