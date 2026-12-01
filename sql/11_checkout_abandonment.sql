-- 11_checkout_abandonment.sql  ·  STEP 11 of 12
-- What happens to sessions closest to buying?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: WHERE CART SESSIONS STOP ────────────────────────────────
-- Each cart session placed at the furthest stage it reached

WITH cart_sessions AS (
    SELECT * FROM `ga4_analysis.sessions` WHERE reached_cart = 1
),
totals AS (
    SELECT COUNT(*) AS t_cart FROM cart_sessions
)
SELECT
    CASE
        WHEN c.purchased = 1        THEN '5. Completed purchase'
        WHEN c.reached_payment = 1  THEN '4. Stopped after payment info'
        WHEN c.reached_shipping = 1 THEN '3. Stopped after shipping info'
        WHEN c.reached_checkout = 1 THEN '2. Stopped at checkout start'
        ELSE                             '1. Never started checkout'
    END                                                             AS furthest_stage,
    COUNT(*)                                                        AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_cart)), 2)            AS pct_of_cart_sessions,
    ROUND(AVG(c.page_views), 2)                                     AS avg_page_views,
    ROUND(AVG(c.total_engagement_msec) / 1000, 1)                   AS avg_engagement_sec,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(c.user_type = 'Returning'), COUNT(*)), 2) AS pct_returning
FROM cart_sessions c
CROSS JOIN totals t
GROUP BY furthest_stage
ORDER BY furthest_stage;

-- RESULT
-- furthest stage                  sessions   % of cart   pages   engage_s   %returning
-- 1. Never started checkout          9,226       60.75   11.30      322.8        39.84
-- 3. Stopped after shipping info     2,104       13.85   39.62      463.7        23.24
-- 4. Stopped after payment info      1,010        6.65   26.36      704.5        58.42
-- 5. Completed purchase              2,848       18.75   33.31      947.9        61.48
-- Total cart sessions               15,188
--
-- (no band 2 row: 01 QUERY 3 shows only 2 sessions fire begin_checkout
--  without add_shipping_info)
--
-- FROM 26 NOV (same query, AND session_date >= '2020-11-26' in the first CTE)
-- 1. Never started checkout          8,905       61.09   11.38      324.8        39.91
-- 3. Stopped after shipping info     1,961       13.45   38.88      457.5        24.07
-- 4. Stopped after payment info        958        6.57   26.09      690.1        57.72
-- 5. Completed purchase              2,752       18.88   33.38      946.6        61.48
-- Total cart sessions               14,576
-- → 60.75% never start checkout; 76.76% of shipping-stage stalls are new
--   visitors (75.93% from 26 Nov). The November gap barely changes this table


-- ── QUERY 2: ABANDONMENT BY CHANNEL AND DEVICE ───────────────────────
-- Checkout abandonment by channel and device

SELECT
    channel,
    device_category,
    COUNT(*)                                                        AS checkout_sessions,
    COUNTIF(purchased = 1)                                          AS completed,
    COUNTIF(purchased = 0)                                          AS abandoned,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 0), COUNT(*)), 2)   AS abandonment_pct,
    ROUND(AVG(IF(purchased = 0, total_engagement_msec, NULL)) / 1000, 1) AS abandoner_engagement_sec,
    ROUND(AVG(IF(purchased = 1, total_engagement_msec, NULL)) / 1000, 1) AS purchaser_engagement_sec
FROM `ga4_analysis.sessions`
WHERE reached_checkout = 1
GROUP BY channel, device_category
HAVING COUNT(*) >= 100
ORDER BY checkout_sessions DESC;

-- RESULT
-- channel         device    checkout  done  abandoned  abandon%  aband_s  purch_s
-- Google Organic  desktop      2,364   906      1,458     61.68    505.3    868.5
-- Google Organic  mobile       1,681   670      1,011     60.14    535.7    818.5
-- Self-Referral   desktop      1,501   836        665     44.30    511.3    859.5
-- Self-Referral   mobile       1,097   623        474     43.21    538.5    852.3
-- Referral        desktop      1,001   552        449     44.86    586.0    889.8
-- Referral        mobile         701   419        282     40.23    613.9    935.9
-- Direct          desktop        660   183        477     72.27    514.7    903.7
-- Other           desktop        539   116        423     78.48    503.0    970.8
-- Direct          mobile         444   126        318     71.62    486.5    861.6
-- Other           mobile         354    74        280     79.10    474.2    790.5
-- Obfuscated      desktop        216   122         94     43.52    565.0  1,005.8
-- Obfuscated      mobile        127     67         60     47.24    530.2    813.2
-- Google Paid     desktop        109    32         77     70.64    481.7    804.6
-- → Device makes no real difference; channels split into tiers (40-47%,
--   60-62%, 70-79%)


-- ── QUERY 3: ABANDONERS VS PURCHASERS ────────────────────────────────
-- Profile of checkout sessions that did and didn't order

SELECT
    IF(purchased = 1, 'Purchased', 'Abandoned')                 AS outcome,
    COUNT(*)                                                    AS sessions,
    ROUND(AVG(total_events), 2)                                 AS avg_events,
    ROUND(AVG(page_views), 2)                                   AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                 AS avg_engagement_sec,
    ROUND(AVG(engagement_events), 2)                            AS avg_engagement_events,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(user_type = 'Returning'), COUNT(*)), 2) AS pct_returning,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(channel = 'Unknown'), COUNT(*)), 2)     AS pct_unattributed
FROM `ga4_analysis.sessions`
WHERE reached_checkout = 1
GROUP BY outcome
ORDER BY outcome;

-- RESULT
--                         Abandoned   Purchased
-- sessions                    6,261       4,845
-- avg_events                 102.74      107.32
-- avg_page_views              35.08       30.97
-- avg_engagement_sec          523.1       869.7
-- avg_engagement_events       33.47       28.71
-- pct_returning               34.44       64.17
-- pct_unattributed             0.06        0.02
-- → Purchasers spend 870s vs 523s and are 64% returning vs 34%