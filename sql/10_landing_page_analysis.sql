-- 10_landing_page_analysis.sql  ·  STEP 10 of 12
-- Where do sessions arrive, and is it where the money is?
-- Source: ga4_analysis.sessions, raw export

-- ── QUERY 1: TOP ENTRY PAGES ─────────────────────────────────────────
-- Entry pages by sessions, URL variants merged

SELECT
    entry_page_label                                                AS page,
    COUNT(*)                                                        AS sessions,
    ROUND(100 * COUNT(*) /
        (SELECT COUNT(*) FROM `ga4_analysis.sessions`), 2)          AS pct_of_sessions
FROM `ga4_analysis.sessions`
GROUP BY page
ORDER BY sessions DESC
LIMIT 15;

-- RESULT
-- page                                sessions   % of sessions
-- Homepage                             161,673           44.89
-- Apparel                               40,174           11.16
-- Shop By Brand > YouTube               25,300            7.03
-- Apparel > Google Dino Game Tee        18,793            5.22
-- Store home                            14,972            4.16
-- Apparel > Mens > Mens T Shirts         7,237            2.01
-- Lifestyle > Drinkware                  5,746            1.60
-- Apparel > Mens                         5,502            1.53
-- Sign in                                4,313            1.20
-- Lifestyle > Bags                       4,183            1.16
-- Basket                                 4,173            1.16
-- Shop By Brand > Google                 3,909            1.09
-- Clearance                              3,445            0.96
-- New                                    3,085            0.86
-- Policy: Frequently Asked Qs            3,015            0.84
-- → The homepage takes 44.89% of entries once its 9 URLs are merged


-- ── QUERY 2: ENTRY PAGE PERFORMANCE ──────────────────────────────────
-- Bounce, conversion and revenue by entry page (500+ sessions)

SELECT
    entry_page_label                                                  AS page,
    COUNT(*)                                                          AS sessions,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2) AS bounce_ga4_pct,
    ROUND(AVG(page_views), 2)                                         AS avg_page_views,
    ROUND(AVG(total_engagement_msec) / 1000, 1)                       AS avg_engagement_sec,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_view_item = 1), COUNT(*)), 2) AS pct_view_item,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(reached_cart = 1), COUNT(*)), 2)  AS pct_cart,
    COUNTIF(purchased = 1)                                            AS purchases,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SUM(revenue), 2)                                            AS revenue,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2)                     AS rev_per_session
FROM `ga4_analysis.sessions`
GROUP BY page
HAVING COUNT(*) >= 500
ORDER BY sessions DESC
LIMIT 30;

-- RESULT
-- Site baselines: bounce 32.82% · 3.75 pages · 70.3 sec
--                 21.39% view item · 1.35% CVR · $1.01 per session
--
-- page                            sessions  bounce  pages  engage_s  view%  cart%  purch   CVR   revenue  rev/sess
-- Homepage                         161,673   26.10   4.96      92.0  20.61   5.75  2,731  1.69  $199,740     1.24
-- Apparel                           40,174   37.21   2.16      30.7   8.85   1.46    138  0.34   $11,963     0.30
-- Shop By Brand > YouTube           25,300   29.38   2.42      43.6  18.28   2.53     61  0.24    $2,006     0.08
-- Apparel > Google Dino Game Tee    18,793   54.41   1.52       6.9  11.71   0.07      1  0.01       $73     0.00
-- Store home                        14,972   37.35   2.27      34.3   9.28   1.88    103  0.69    $7,589     0.51
-- Apparel > Mens > Mens T Shirts     7,237   17.15   3.97      95.1  34.57   6.48     48  0.66    $2,328     0.32
-- Lifestyle > Drinkware              5,746   47.89   2.19      44.7   9.66   1.98     45  0.78    $3,034     0.53
-- Apparel > Mens                     5,502   38.51   4.11      99.6  30.75   7.02    142  2.58   $13,720     2.49
-- Sign in                            4,313   28.24   4.73      79.0  14.07   3.99     89  2.06    $6,070     1.41
-- Lifestyle > Bags                   4,183   46.86   2.15      56.4  12.10   1.67     13  0.31    $1,372     0.33
-- Basket                             4,173   38.87   5.06     106.6  25.21   9.15    249  5.97   $23,955     5.74
-- Shop By Brand > Google             3,909   22.23   6.04     174.3  42.95  12.41    162  4.14   $13,863     3.55
-- Clearance                          3,445   44.88   3.89     105.8  25.92   7.84     89  2.58    $5,825     1.69
-- New                                3,085   46.87   3.57      88.5  23.18   5.41     72  2.33    $4,355     1.41
-- Policy: Frequently Asked Qs        3,015   37.08   1.67      33.9   3.12   0.73      5  0.17      $235     0.08
-- Apparel > YouTube Icon Hoodie      2,430   49.30   1.98      15.5   4.28   0.66      4  0.16       $72     0.03
-- Stationery > Stickers              2,380   27.61   2.88      52.5  26.05   5.00     10  0.42      $345     0.14
-- Site search results                1,710   46.67   2.49      69.4  15.79   2.69     13  0.76      $825     0.48
-- Apparel > Hats                     1,624   34.91   3.12      68.7  27.71   7.39     27  1.66    $1,758     1.08
-- Accessories > Chrome Dinosaur      1,609   40.46   2.12      25.6  88.19   0.87      8  0.50      $456     0.28
-- Accessories                        1,600   49.44   1.87      19.0  10.69   0.56      0  0.00        $0     0.00
-- Bags > Backpacks                   1,549   25.31   3.24      60.3  35.77   3.10      2  0.13      $216     0.14
-- Apparel > Womens                   1,367   43.53   4.26     108.5  29.19   8.41     60  4.39    $5,696     4.17
-- Eco Friendly                       1,354   51.99   3.12      81.2  21.27   3.99     26  1.92    $2,142     1.58
-- Campus Collection                  1,343   51.38   2.81      70.1  18.91   4.47     17  1.27    $1,266     0.94
-- Accessories > Campus Bike          1,079   30.03   2.59      47.0  91.29   1.85      5  0.46      $355     0.33
-- Office                               995   40.00   2.33      30.2   9.75   1.21      1  0.10       $16     0.02
-- Apparel > Kids                       987   44.58   4.23     102.2  27.86   7.09     35  3.55    $2,115     2.14
-- Accessories > Noogler Android          928   27.69   3.55     69.6  93.86   2.69      9  0.97      $267     0.29
-- Stationery                           840   41.67   2.88      75.2  20.71   4.52      6  0.71      $158     0.19
-- → Apparel, YouTube and Dino Game Tee take 23.4% of entries and 3.9% of
--   revenue
-- → Basket converts at 5.97% ($5.74/session); 67.1% of those sessions are
--   returning (QUERY 2B)


-- ── QUERY 2B: WHO ENTERS ON BASKET ───────────────────────────────────
-- Returning share of sessions that start on the basket page

SELECT
    COUNT(*)                                                                AS basket_entries,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(user_type = 'Returning'), COUNT(*)), 1) AS pct_returning
FROM `ga4_analysis.sessions`
WHERE entry_page_label = 'Basket';

-- RESULT
-- basket_entries   4,173
-- pct_returning     67.1


-- ── QUERY 3: URLS MERGED PER PAGE ────────────────────────────────────
-- How many raw URLs collapse into each page

SELECT
    entry_path,
    ANY_VALUE(entry_page_label)                                       AS page,
    COUNT(*)                                                          AS sessions,
    COUNT(DISTINCT entry_page)                                        AS distinct_urls_collapsed,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_bounce_ga4 = 1), COUNT(*)), 2) AS bounce_ga4_pct,
    COUNTIF(purchased = 1)                                            AS purchases,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)     AS cvr_pct,
    ROUND(SUM(revenue), 2)                                            AS revenue
FROM `ga4_analysis.sessions`
GROUP BY entry_path
HAVING COUNT(*) >= 500
ORDER BY sessions DESC
LIMIT 25;

-- RESULT (top rows)
-- entry_path                              page                      sessions  URLs  bounce  purch   revenue   CVR
-- (empty)                                 Homepage                   161,673     9   26.10  2,731  $199,740  1.69
-- /google+redesign/apparel                Apparel                     40,174     1   37.21    138   $11,963  0.34
-- /google+redesign/shop+by+brand/youtube  Shop By Brand > YouTube     25,300     6   29.38     61    $2,006  0.24
-- /google+redesign/apparel/google+dino…   Dino Game Tee               18,793     3   54.41      1       $73  0.01
-- /store.html                             Store home                  14,972     3   37.35    103    $7,589  0.69
-- /google+redesign/apparel/mens/mens+t…   Mens T Shirts                7,237     3   17.15     48    $2,328  0.66
-- /google+redesign/lifestyle/drinkware    Lifestyle > Drinkware        5,746     2   47.89     45    $3,034  0.78
-- /google+redesign/apparel/mens           Apparel > Mens               5,502     4   38.51    142   $13,720  2.58
-- /signin.html                            Sign in                      4,313     1   28.24     89    $6,070  2.06
-- /google+redesign/lifestyle/bags         Lifestyle > Bags             4,183     3   46.86     13    $1,372  0.31
-- /basket.html                            Basket                       4,173     1   38.87    249   $23,955  5.97
-- /google+redesign/shop+by+brand/google   Shop By Brand > Google       3,909     2   22.23    162   $13,863  4.14
-- /google+redesign/clearance              Clearance                    3,445     2   44.88     89    $5,825  2.58
-- /google+redesign/new                    New                          3,084     2   46.89     72    $4,355  2.33
-- /store-policies/frequently-asked-qs     Policy: Frequently Asked…    3,015     1   37.08      5      $235  0.17
-- (page labels shortened to fit. New shows 3,084 here and 3,085 in QUERY 1:
--  one session enters on a second /new path that QUERY 1 merges by label)
-- → 11 of the 15 largest entry pages merge more than one URL


-- ── QUERY 3B: HOMEPAGE BY HOSTNAME ───────────────────────────────────
-- Homepage performance on each of its three hostnames

SELECT
    RTRIM(LOWER(REGEXP_EXTRACT(entry_page, r'^https?://([^/]+)')), '.') AS host,
    COUNT(*)                                                       AS sessions,
    COUNTIF(purchased = 1)                                         AS purchases,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(purchased = 1), COUNT(*)), 2)  AS cvr_pct,
    ROUND(SUM(revenue), 2)                                         AS revenue,
    ROUND(SAFE_DIVIDE(SUM(revenue), COUNT(*)), 2)                  AS rev_per_session
FROM `ga4_analysis.sessions`
WHERE entry_path = ''
GROUP BY host
ORDER BY sessions DESC;

-- RESULT
-- host                              sessions  purch   CVR    revenue  rev/sess
-- shop.googlemerchandisestore.com     96,223  2,367  2.46   $172,528      1.79
-- googlemerchandisestore.com          39,015    201  0.52    $17,152      0.44
-- www.googlemerchandisestore.com      26,435    163  0.62    $10,060      0.38
-- → Shop host converts 2.46%; the other two 0.52% and 0.62%


-- ── QUERY 4: MOST VIEWED PAGES (RAW TABLE) ───────────────────────────
-- Page views rather than entries

SELECT
    `ga4_analysis.page_label`(
        (SELECT value.string_value FROM UNNEST(event_params)
         WHERE key = 'page_location'))  AS page,
    COUNT(*)                            AS page_views,
    COUNT(DISTINCT user_pseudo_id)      AS distinct_users,
    ROUND(SAFE_DIVIDE(COUNT(*), COUNT(DISTINCT user_pseudo_id)), 2) AS views_per_user
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND event_name = 'page_view'
GROUP BY page
ORDER BY page_views DESC
LIMIT 15;

-- RESULT
-- page                             page_views    users   views/user
-- Homepage                            287,647  130,840         2.20
-- Apparel                              81,685   50,194         1.63
-- Basket                               78,900   22,728         3.47
-- Store home                           73,594   32,339         2.28
-- Apparel > Mens                       47,676   22,324         2.14
-- Shop By Brand > YouTube              43,572   28,412         1.53
-- Sign in                              40,887   21,518         1.90
-- Clearance                            38,340   20,941         1.83
-- New                                  28,952   18,317         1.58
-- Apparel > Google Dino Game Tee       28,136   19,401         1.45
-- Site search results                  27,315   14,906         1.83
-- Lifestyle > Drinkware                25,854   15,607         1.66
-- Lifestyle > Bags                     22,760   14,538         1.57
-- Campus Collection                    20,903   15,559         1.34
-- Checkout: your information           19,706    9,689         2.03
-- → Basket is 3rd by views with 3.47 views per user, the highest on the list


-- ── QUERY 4B: VIEWED VERSUS ENTERED ──────────────────────────────────
-- Page views and entry sessions side by side for the most viewed pages

WITH v AS (
    SELECT `ga4_analysis.page_label`(
               (SELECT value.string_value FROM UNNEST(event_params)
                WHERE key = 'page_location')) AS page,
           COUNT(*) AS page_views
    FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
    WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
      AND event_name = 'page_view'
    GROUP BY page
),
e AS (
    SELECT entry_page_label AS page, COUNT(*) AS entry_sessions
    FROM `ga4_analysis.sessions`
    GROUP BY page
)
SELECT
    v.page,
    v.page_views,
    IFNULL(e.entry_sessions, 0)                                         AS entries,
    RANK() OVER (ORDER BY v.page_views DESC)                            AS views_rank,
    RANK() OVER (ORDER BY IFNULL(e.entry_sessions, 0) DESC)             AS entry_rank,
    ROUND(100 * SAFE_DIVIDE(IFNULL(e.entry_sessions, 0), v.page_views), 1) AS entries_per_100_views
FROM v
LEFT JOIN e ON e.page = v.page
ORDER BY v.page_views DESC
LIMIT 15;

-- RESULT
-- page                             views    entries  views rank  entry rank  entries/100 views
-- Homepage                       287,647    161,673           1           1               56.2
-- Apparel                         81,685     40,174           2           2               49.2
-- Basket                          78,900      4,173           3          11                5.3
-- Store home                      73,594     14,972           4           5               20.3
-- Apparel > Mens                  47,676      5,502           5           8               11.5
-- Shop By Brand > YouTube         43,572     25,300           6           3               58.1
-- Sign in                         40,887      4,313           7           9               10.5
-- Clearance                       38,340      3,445           8          13                9.0
-- New                             28,952      3,085           9          14               10.7
-- Apparel > Google Dino Game Tee  28,136     18,793          10           4               66.8
-- Site search results             27,315      1,710          11          18                6.3
-- Lifestyle > Drinkware           25,854      5,746          12           7               22.2
-- Lifestyle > Bags                22,760      4,183          13          10               18.4
-- Campus Collection               20,903      1,343          14          25                6.4
-- Checkout: your information      19,706        295          15          55                1.5
-- → Dino Game Tee (66.8) and the YouTube page (58.1) are mostly reached as
--   the first page of a session
-- → Basket (5.3) and checkout (1.5) are mostly reached during a session