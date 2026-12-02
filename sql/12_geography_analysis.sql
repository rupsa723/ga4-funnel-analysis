-- 12_geography_analysis.sql  ·  STEP 12 of 12
-- Does geography explain anything?
-- Source: ga4_analysis.sessions

-- ── QUERY 1: TOP MARKETS BY REVENUE ──────────────────────────────────
-- Markets by revenue, with session and revenue shares

WITH totals AS (
    SELECT COUNT(*) AS t_sessions, SUM(revenue) AS t_revenue
    FROM `ga4_analysis.sessions`
)
SELECT
    IFNULL(s.country, '(not set)')                                  AS country,
    COUNT(*)                                                        AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*), MAX(t.t_sessions)), 2)        AS pct_of_sessions,
    COUNTIF(s.purchased = 1)                                        AS purchases,
    ROUND(SUM(s.revenue), 2)                                        AS revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(s.revenue), MAX(t.t_revenue)), 2)   AS pct_of_revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(s.purchased = 1), COUNT(*)), 2) AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNTIF(s.purchased = 1)), 2) AS aov,
    ROUND(SAFE_DIVIDE(SUM(s.revenue), COUNT(*)), 2)                 AS rev_per_session
FROM `ga4_analysis.sessions` s
CROSS JOIN totals t
GROUP BY country
HAVING COUNT(*) >= 50
ORDER BY revenue DESC
LIMIT 20;

-- RESULT
-- country          sessions  %sess  purch    revenue   %rev   CVR     AOV  rev/sess
-- United States     158,155  43.92  2,117  $160,573  44.34  1.34   75.85      1.02
-- India              33,769   9.38    449   $34,986   9.66  1.33   77.92      1.04
-- Canada             26,824   7.45    390   $32,799   9.06  1.45   84.10      1.22
-- United Kingdom     11,327   3.15    151   $11,458   3.16  1.33   75.88      1.01
-- Spain               6,667   1.85     99    $7,681   2.12  1.48   77.59      1.15
-- France              7,162   1.99    102    $6,650   1.84  1.42   65.20      0.93
-- China               6,258   1.74     80    $6,623   1.83  1.28   82.79      1.06
-- Japan               4,732   1.31     76    $5,752   1.59  1.61   75.68      1.22
-- Turkey              3,646   1.01     54    $5,345   1.48  1.48   98.98      1.47
-- Germany             6,393   1.78     81    $5,288   1.46  1.27   65.28      0.83
-- Italy               4,998   1.39     55    $4,967   1.37  1.10   90.31      0.99
-- Australia           3,341   0.93     46    $4,378   1.21  1.38   95.17      1.31
-- Taiwan              6,057   1.68     80    $4,238   1.17  1.32   52.98      0.70
-- Brazil              3,596   1.00     55    $4,177   1.15  1.53   75.95      1.16
-- Netherlands         4,073   1.13     61    $3,991   1.10  1.50   65.43      0.98
-- Singapore           4,741   1.32     55    $3,824   1.06  1.16   69.53      0.81
-- South Korea         4,523   1.26     52    $3,543   0.98  1.15   68.13      0.78
-- Mexico              3,031   0.84     42    $3,211   0.89  1.39   76.45      1.06
-- Malaysia            1,872   0.52     31    $3,121   0.86  1.66  100.68      1.67
-- Poland              3,142   0.87     50    $2,989   0.83  1.59   59.78      0.95
-- → The US is 43.92% of sessions and 44.34% of revenue. Conversion runs
--   1.10-1.66% across these 20 markets


-- ── QUERY 2: REVENUE PER SESSION BY MARKET ───────────────────────────
-- Markets with 1,000+ sessions and 20+ orders, ranked by revenue per session

SELECT
    country,
    COUNT(*)                                                        AS sessions,
    COUNTIF(purchased = 1)                                          AS purchases,
    ROUND(SUM(revenue), 2)                                          AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)   AS cvr_pct,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNTIF(purchased = 1)), 2)     AS aov,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2)                   AS rev_per_session
FROM `ga4_analysis.sessions`
WHERE country IS NOT NULL
GROUP BY country
HAVING COUNT(*) >= 1000 AND COUNTIF(purchased = 1) >= 20
ORDER BY rev_per_session DESC
LIMIT 20;

-- RESULT
-- country          sessions  purch    revenue   CVR     AOV  rev/sess
-- Malaysia            1,872     31    $3,121  1.66  100.68      1.67
-- Thailand            1,586     27    $2,562  1.70   94.89      1.62
-- Turkey              3,646     54    $5,345  1.48   98.98      1.47
-- Australia           3,341     46    $4,378  1.38   95.17      1.31
-- Greece              1,337     21    $1,725  1.57   82.14      1.29
-- Colombia            1,701     31    $2,130  1.82   68.71      1.25
-- Japan               4,732     76    $5,752  1.61   75.68      1.22
-- Canada             26,824    390   $32,799  1.45   84.10      1.22
-- Ireland             2,147     32    $2,483  1.49   77.59      1.16
-- Brazil              3,596     55    $4,177  1.53   75.95      1.16
-- Spain               6,667     99    $7,681  1.48   77.59      1.15
-- China               6,258     80    $6,623  1.28   82.79      1.06
-- Mexico              3,031     42    $3,211  1.39   76.45      1.06
-- India              33,769    449   $34,986  1.33   77.92      1.04
-- Vietnam             1,537     22    $1,604  1.43   72.91      1.04
-- Russia              2,336     40    $2,378  1.71   59.45      1.02
-- United States     158,155  2,117  $160,573  1.34   75.85      1.02
-- United Kingdom     11,327    151   $11,458  1.33   75.88      1.01
-- Italy               4,998     55    $4,967  1.10   90.31      0.99
-- Netherlands         4,073     61    $3,991  1.50   65.43      0.98
-- → On this list the US ranks 17th of 20 at $1.02, level with Russia


-- ── QUERY 3: CHANNEL MIX IN THE TOP 8 MARKETS ────────────────────────
-- Channel shares within each large market

SELECT
    country,
    channel,
    COUNT(*)                                                      AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNT(*),
        SUM(COUNT(*)) OVER (PARTITION BY country)), 2)            AS pct_of_country_sessions,
    COUNTIF(purchased = 1)                                        AS purchases,
    ROUND(SUM(revenue), 2)                                        AS revenue,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2) AS cvr_pct
FROM `ga4_analysis.sessions`
WHERE country IN (
    SELECT country
    FROM `ga4_analysis.sessions`
    GROUP BY country
    ORDER BY COUNT(*) DESC
    LIMIT 8
)
GROUP BY country, channel
ORDER BY country, sessions DESC;

-- RESULT (share range across all eight markets)
-- Markets: United States, India, Canada, United Kingdom, France,
--          Germany, China, Spain
--
-- channel          share range        CVR range
-- Google Organic   26.26% - 27.81%    1.36% - 1.91%
-- Unknown          26.16% - 27.39%    0.00%  (1 order in total)
-- Self-Referral    15.99% - 17.50%    2.32% - 2.58%
-- Direct           10.15% - 10.97%    0.30% - 1.29%
-- Other             8.61% -  9.42%    0.32% - 0.73%
-- Referral          5.74% -  6.75%    3.24% - 5.88%
-- Google Paid       2.05% -  2.39%    0.00% - 2.16%
-- Obfuscated        1.45% -  2.06%    1.65% - 7.22%
-- → Every channel holds nearly the same share in all 8 markets


-- ── QUERY 4: IS COUNTRY LINKED TO SOURCE? ────────────────────────────
-- Where do regional search engines' sessions come from?

SELECT
    session_source,
    country,
    COUNT(*) AS sessions
FROM `ga4_analysis.sessions`
WHERE session_source IN ('baidu', 'yandex.ru')
GROUP BY session_source, country
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY session_source ORDER BY COUNT(*) DESC) <= 5
ORDER BY session_source, sessions DESC;

-- RESULT
-- source      country           sessions
-- baidu       United States          293
-- baidu       India                   59
-- baidu       Canada                  43
-- baidu       United Kingdom          26
-- baidu       France                  21
-- yandex.ru   United States           19
-- yandex.ru   Canada                   7
-- yandex.ru   India                    5
-- yandex.ru   France                   3
-- yandex.ru   Vietnam                  2
-- → For both Baidu (Chinese) and Yandex (Russian) the US is the largest
--   source country, and neither has China or Russia in its top 5. Country seems unlinked to
--   source here, so results by country describe the sample, not markets


-- ─────────────────────────────────────────────────────────────────────
-- SUMMARY: device - almost nothing · country - not testable here ·
-- time - volume, plus three tracking defects · channel - bounce and the
-- checkout->payment step · visit count - goes with most revenue ·
-- entry page - where the weak traffic lands