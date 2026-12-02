-- 01_funnel_analysis.sql  ·  STEP 1 of 12
-- Where does the funnel lose people?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: SEVEN-STAGE FUNNEL ──────────────────────────────────────
-- Sessions reaching each stage and the step-to-step rate

WITH c AS (
    SELECT
        COUNT(*)                        AS all_sessions,
        COUNTIF(has_session_start = 1)  AS s1,
        COUNTIF(reached_view_item = 1)  AS s2,
        COUNTIF(reached_cart = 1)       AS s3,
        COUNTIF(reached_checkout = 1)   AS s4,
        COUNTIF(reached_shipping = 1)   AS s5,
        COUNTIF(reached_payment = 1)    AS s6,
        COUNTIF(purchased = 1)          AS s7
    FROM `ga4_analysis.sessions`
),
stages AS (
    SELECT 0 AS stage_no, 'All Sessions' AS stage, all_sessions AS sessions FROM c
    UNION ALL SELECT 1, 'Session Start',  s1 FROM c
    UNION ALL SELECT 2, 'View Item',      s2 FROM c
    UNION ALL SELECT 3, 'Add to Cart',    s3 FROM c
    UNION ALL SELECT 4, 'Begin Checkout', s4 FROM c
    UNION ALL SELECT 5, 'Shipping Info',  s5 FROM c
    UNION ALL SELECT 6, 'Payment Info',   s6 FROM c
    UNION ALL SELECT 7, 'Purchase',       s7 FROM c
)
SELECT
    stage_no,
    stage,
    sessions,
    ROUND(100 * SAFE_DIVIDE(sessions,
        MAX(IF(stage_no = 0, sessions, NULL)) OVER ()), 2)  AS pct_of_all_sessions,
    sessions - LAG(sessions) OVER (ORDER BY stage_no)       AS change_from_prev,
    ROUND(100 * SAFE_DIVIDE(sessions,
        LAG(sessions) OVER (ORDER BY stage_no)), 2)         AS step_conv_pct,
    ROUND(100 - 100 * SAFE_DIVIDE(sessions,
        LAG(sessions) OVER (ORDER BY stage_no)), 2)         AS step_dropoff_pct
FROM stages
ORDER BY stage_no;

-- RESULT
-- stage             sessions   % of all   step conv   step drop
-- All Sessions       360,129     100.00           —           —
-- Session Start      354,857      98.54       98.54        1.46
-- View Item           77,020      21.39       21.70       78.30
-- Add to Cart         15,188       4.22       19.72       80.28
-- Begin Checkout      11,106       3.08       73.12       26.88
-- Shipping Info       11,105       3.08       99.99        0.01
-- Payment Info         6,815       1.89       61.37       38.63
-- Purchase             4,848       1.35       71.14       28.86
-- → 78.6% of sessions (283,109) never view a product: the largest loss in
--   sessions
-- → 43.6% of checkout sessions order (4,845 of 11,106)


-- ── QUERY 2: STRICT FUNNEL ───────────────────────────────────────────
-- Same stages, counting a stage only if every earlier stage happened in
-- the session

WITH c AS (
    SELECT
        COUNT(*) AS all_sessions,
        COUNTIF(reached_view_item = 1) AS s2,
        COUNTIF(reached_view_item = 1 AND reached_cart = 1) AS s3,
        COUNTIF(reached_view_item = 1 AND reached_cart = 1
            AND reached_checkout = 1) AS s4,
        COUNTIF(reached_view_item = 1 AND reached_cart = 1
            AND reached_checkout = 1 AND reached_shipping = 1) AS s5,
        COUNTIF(reached_view_item = 1 AND reached_cart = 1
            AND reached_checkout = 1 AND reached_shipping = 1
            AND reached_payment = 1) AS s6,
        COUNTIF(reached_view_item = 1 AND reached_cart = 1
            AND reached_checkout = 1 AND reached_shipping = 1
            AND reached_payment = 1 AND purchased = 1) AS s7
    FROM `ga4_analysis.sessions`
),
stages AS (
    SELECT 1 AS stage_no, 'All Sessions'   AS stage, all_sessions AS sessions FROM c
    UNION ALL SELECT 2, 'View Item',       s2 FROM c
    UNION ALL SELECT 3, 'Add to Cart',     s3 FROM c
    UNION ALL SELECT 4, 'Begin Checkout',  s4 FROM c
    UNION ALL SELECT 5, 'Shipping Info',   s5 FROM c
    UNION ALL SELECT 6, 'Payment Info',    s6 FROM c
    UNION ALL SELECT 7, 'Purchase',        s7 FROM c
)
SELECT
    stage_no,
    stage,
    sessions AS strict_sessions,
    ROUND(100 * SAFE_DIVIDE(sessions,
        LAG(sessions) OVER (ORDER BY stage_no)), 2) AS step_conv_pct
FROM stages
ORDER BY stage_no;

-- RESULT
-- (independent and gap columns added from QUERY 1 for comparison)
-- stage             strict     independent    gap    step conv
-- All Sessions     360,129         360,129       0          —
-- View Item         77,020          77,020       0      21.39
-- Add to Cart       15,173          15,188      15      19.70
-- Begin Checkout     5,959          11,106   5,147      39.27
-- Shipping Info      5,959          11,105   5,146     100.00
-- Payment Info       3,858           6,815   2,957      64.74
-- Purchase           2,848           4,848   2,000      73.82
-- → 0.79% of sessions pass every stage in one session; 2,000 orders have no
--   add_to_cart


-- ── QUERY 3: IS SHIPPING INFO A SEPARATE STAGE? ──────────────────────
-- Do begin_checkout and add_shipping_info fire separately?

SELECT
    COUNTIF(reached_checkout = 1 AND reached_shipping = 1) AS both_fired,
    COUNTIF(reached_checkout = 1 AND reached_shipping = 0) AS checkout_only,
    COUNTIF(reached_checkout = 0 AND reached_shipping = 1) AS shipping_only,
    COUNTIF(reached_checkout = 1)                          AS any_checkout,
    ROUND(100 * SAFE_DIVIDE(
        COUNTIF(reached_checkout = 1 AND reached_shipping = 1),
        COUNTIF(reached_checkout = 1)), 2)                 AS pct_overlap
FROM `ga4_analysis.sessions`;

-- RESULT
-- both_fired      11,104
-- checkout_only        2
-- shipping_only        1
-- any_checkout    11,106
-- pct_overlap      99.98
-- → No: 99.98% overlap, so the funnel has six real stages


-- ── QUERY 4: CHECKOUTS AND ORDERS WITH NO ADD_TO_CART ────────────────
-- How many skip the cart stage, and how many before 26 Nov?

SELECT
    COUNTIF(reached_checkout = 1 AND reached_cart = 0)     AS checkout_without_cart,
    COUNTIF(reached_checkout = 1 AND reached_cart = 0
            AND session_date < '2020-11-26')             AS checkout_without_cart_before_26nov,
    COUNTIF(purchased = 1 AND reached_cart = 0)            AS orders_without_cart,
    COUNTIF(purchased = 1 AND reached_cart = 0
            AND session_date < '2020-11-26')             AS orders_without_cart_before_26nov,
    COUNTIF(purchased = 1 AND reached_checkout = 0)        AS orders_without_checkout,
    COUNTIF(reached_cart = 1 AND reached_view_item = 0)    AS cart_without_view
FROM `ga4_analysis.sessions`;

-- RESULT
-- checkout_without_cart                 5,145
-- checkout_without_cart_before_26nov    3,383
-- orders_without_cart                   2,000
-- orders_without_cart_before_26nov      1,127
-- orders_without_checkout                   3
-- cart_without_view                        15
-- → 1,127 of the 2,000 cart-less orders fall before 26 Nov, when
--   add_to_cart was missing


-- ── QUERY 5: ORDERS GAINED PER +1 POINT ──────────────────────────────
-- Rank stages by orders gained from one more point. Run again with the
-- WHERE line on

WITH s AS (
    SELECT * FROM `ga4_analysis.sessions`
    -- WHERE session_date >= '2020-11-26'
),
stages AS (
    SELECT 0 AS stage_no, 'All Sessions' AS stage,
           COUNT(*) AS sessions, COUNTIF(purchased = 1) AS orders FROM s
    UNION ALL SELECT 1, 'Session Start',  COUNTIF(has_session_start = 1),
           COUNTIF(has_session_start = 1 AND purchased = 1) FROM s
    UNION ALL SELECT 2, 'View Item',      COUNTIF(reached_view_item = 1),
           COUNTIF(reached_view_item = 1 AND purchased = 1) FROM s
    UNION ALL SELECT 3, 'Add to Cart',    COUNTIF(reached_cart = 1),
           COUNTIF(reached_cart = 1 AND purchased = 1) FROM s
    UNION ALL SELECT 4, 'Begin Checkout', COUNTIF(reached_checkout = 1),
           COUNTIF(reached_checkout = 1 AND purchased = 1) FROM s
    UNION ALL SELECT 5, 'Payment Info',   COUNTIF(reached_payment = 1),
           COUNTIF(reached_payment = 1 AND purchased = 1) FROM s
    UNION ALL SELECT 6, 'Purchase',       COUNTIF(purchased = 1),
           COUNTIF(purchased = 1) FROM s
)
SELECT
    stage_no,
    stage,
    sessions,
    ROUND(100 * SAFE_DIVIDE(sessions,
        LAG(sessions) OVER (ORDER BY stage_no)), 2)      AS step_conv_pct,
    ROUND(100 * SAFE_DIVIDE(orders, sessions), 2)        AS order_rate_pct,
    ROUND(LAG(sessions) OVER (ORDER BY stage_no) * 0.01
          * SAFE_DIVIDE(orders, sessions), 0)            AS orders_per_1pp
FROM stages
ORDER BY stage_no;

-- RESULT
-- FULL WINDOW
-- stage             sessions   step conv   order rate   per +1pp
-- All Sessions       360,129           —         1.35          —
-- Session Start      354,857       98.54         1.34         48
-- View Item           77,020       21.70         6.10        216
-- Add to Cart         15,188       19.72        18.75        144
-- Begin Checkout      11,106       73.12        43.63         66
-- Payment Info         6,815       61.36        71.09         79
-- Purchase             4,848       71.14       100.00         68
--
-- FROM 26 NOVEMBER (WHERE line uncommented)
-- All Sessions       271,105           —         1.34          —
-- Session Start      267,358       98.62         1.34         36
-- View Item           55,498       20.76         6.30        169
-- Add to Cart         14,576       26.26        18.88        105
-- Begin Checkout       7,432       50.99        48.76         71
-- Payment Info         4,951       66.62        73.20         54
-- Purchase             3,625       73.22       100.00         50
-- Orders without add_to_cart from 26 Nov: 3,625 - 2,752 cart sessions that
-- ordered (11 QUERY 1) = 873, or 24.1%
-- → One more point of step conversion into View Item is worth 216 orders
--   at current order rates (169 from 26 Nov); Add to Cart 144 (105)