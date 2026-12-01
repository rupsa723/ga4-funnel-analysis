-- 06_funnel_by_channel.sql  ·  STEP 6 of 12
-- Does channel explain where the funnel leaks?
-- Source: ga4_analysis.sessions (Unknown excluded)

-- ── QUERY 1: STAGE REACH BY CHANNEL ──────────────────────────────────
-- Share of each channel's sessions reaching each stage

SELECT
    channel,
    COUNT(*)                                                                  AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_view_item = 1), COUNT(*)), 2)     AS pct_view_item,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_cart = 1), COUNT(*)), 2)          AS pct_cart,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_checkout = 1), COUNT(*)), 2)      AS pct_checkout,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_payment = 1), COUNT(*)), 2)       AS pct_payment,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)             AS pct_purchase
FROM `ga4_analysis.sessions`
WHERE channel != 'Unknown'
GROUP BY channel
ORDER BY sessions DESC;

-- RESULT
-- channel          sessions   view    cart   checkout   payment   purchase
-- Google Organic     96,345  26.84    5.17       4.29      2.45       1.66
-- Self-Referral      61,375  29.97    6.58       4.33      3.31       2.44
-- Direct             37,839  22.81    4.24       2.98      1.20       0.83
-- Other              32,790  21.83    3.84       2.79      0.95       0.60
-- Referral           22,396  32.81    9.05       7.77      5.89       4.44
-- Google Paid         7,672  21.58    3.53       2.35      0.83       0.61
-- Obfuscated          6,394  23.91    6.66       5.49      4.27       3.05
-- → Referral leads at every stage: 32.81% view a product and 4.44% order


-- ── QUERY 2: STEP CONVERSION BY CHANNEL ──────────────────────────────
-- Step-to-step rate by channel (cart steps affected by the November
-- gap)

SELECT
    channel,
    COUNT(*)                                                       AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_view_item = 1),
        COUNT(*)), 2)                                              AS session_to_view_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_cart = 1),
        COUNTIF(reached_view_item = 1)), 2)                        AS view_to_cart_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_checkout = 1),
        COUNTIF(reached_cart = 1)), 2)                             AS cart_to_checkout_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_payment = 1),
        COUNTIF(reached_checkout = 1)), 2)                         AS checkout_to_payment_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1),
        COUNTIF(reached_payment = 1)), 2)                          AS payment_to_purchase_pct
FROM `ga4_analysis.sessions`
WHERE channel != 'Unknown'
GROUP BY channel
HAVING COUNT(*) >= 5000
ORDER BY sessions DESC;

-- RESULT
-- channel          sessions  sess>view  view>cart  cart>chkout  chkout>pay  pay>purch
-- Google Organic     96,345      26.84      19.25        82.93       57.18      67.94
-- Self-Referral      61,375      29.97      21.96        65.77       76.48      73.57
-- Direct             37,839      22.81      18.61        70.24       40.16      69.54
-- Other              32,790      21.83      17.59        72.76       33.95      63.34
-- Referral           22,396      32.81      27.58        85.84       75.80      75.36
-- Google Paid         7,672      21.58      16.36        66.42       35.56      73.44
-- Obfuscated          6,394      23.91      27.86        82.39       77.78      71.43
-- ATTRIBUTED*                    26.65      20.70        75.99       61.37      71.14
-- *all channels except Unknown combined; not returned by this query
-- → Checkout -> payment is where channels split: 34-40% for Direct, Other,
--   Google Paid vs 76-78% for
-- → Referral, Self-Referral, Obfuscated. The export can't say why