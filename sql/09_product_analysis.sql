-- 09_product_analysis.sql  ·  STEP 9 of 12
-- What did people buy?
-- Source: ga4_analysis.items, ga4_analysis.sessions

-- ── QUERY 1: TOP 10 PRODUCTS ─────────────────────────────────────────
-- Products by revenue

WITH totals AS (
    SELECT SUM(item_revenue) AS t_revenue FROM `ga4_analysis.items`
)
SELECT
    i.item_name,
    ANY_VALUE(i.primary_category)                                   AS primary_category,
    SUM(i.quantity)                                                 AS units_sold,
    COUNT(DISTINCT i.session_id)                                    AS orders,
    ROUND(SUM(i.item_revenue), 2)                                   AS revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(i.item_revenue), MAX(t.t_revenue)), 2) AS pct_of_item_revenue,
    ROUND(SAFE_DIVIDE(SUM(i.item_revenue), SUM(i.quantity)), 2)     AS avg_unit_price
FROM `ga4_analysis.items` i
CROSS JOIN totals t
GROUP BY i.item_name
ORDER BY revenue DESC
LIMIT 10;

-- RESULT
-- product                                  primary category      units  orders  revenue   %rev   unit $
-- Google Zip Hoodie F/C                    Apparel                 273     225  $13,788   3.81   50.51
-- Google Crewneck Sweatshirt Navy          Uncategorized Items     236     190  $10,714   2.96   45.40
-- Google Men's Tech Fleece Grey            Apparel                 134      93   $9,965   2.75   74.37
-- Google Badge Heavyweight Pullover Black  Apparel                 201     154   $9,712   2.68   48.32
-- Super G Unisex Joggers                   Shop by Brand           308     227   $9,529   2.63   30.94
-- Google Crewneck Sweatshirt Green         Apparel                 184     152   $8,382   2.31   45.55
-- Google Sherpa Zip Hoodie Charcoal        Apparel                 115      94   $6,397   1.77   55.63
-- Google Men's Puff Jacket Black           Apparel                  64      55   $6,187   1.71   96.67
-- Google Men's Tech Fleece Vest Charcoal   Apparel                  84      63   $5,549   1.53   66.06
-- Google Women's Puff Jacket Black         Apparel                  57      47   $5,313   1.47   93.21
-- → No product exceeds 3.81% of item revenue; the top ten are 23.62%


-- ── QUERY 2: REVENUE BY CATEGORY ─────────────────────────────────────
-- Revenue by category, and is the field usable?

WITH totals AS (
    SELECT SUM(item_revenue) AS t_revenue FROM `ga4_analysis.items`
)
SELECT
    i.item_category_clean                                           AS item_category,
    COUNT(DISTINCT i.item_name)                                     AS distinct_products,
    SUM(i.quantity)                                                 AS units_sold,
    COUNT(DISTINCT i.session_id)                                    AS orders,
    ROUND(SUM(i.item_revenue), 2)                                   AS revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(i.item_revenue), MAX(t.t_revenue)), 2) AS pct_of_item_revenue,
    ROUND(SAFE_DIVIDE(SUM(i.item_revenue), COUNT(DISTINCT i.session_id)), 2) AS revenue_per_order,
    ROUND(SAFE_DIVIDE(SUM(i.item_revenue), SUM(i.quantity)), 2)     AS avg_unit_price
FROM `ga4_analysis.items` i
CROSS JOIN totals t
GROUP BY item_category
ORDER BY revenue DESC;

-- RESULT
-- category                products  units  orders   revenue   %rev   rev/order  unit $
-- Apparel                       95  5,447   2,627  $171,727  47.42      65.37   31.53
-- New                           44  2,132     942   $25,813   7.13      27.40   12.11
-- Bags                          23  1,053     513   $23,860   6.59      46.51   22.66
-- Campus Collection             67  2,184     761   $20,061   5.54      26.36    9.19
-- Accessories                   41  2,006     794   $17,815   4.92      22.44    8.88
-- Uncategorized Items           14    810     441   $17,394   4.80      39.44   21.47
-- Shop by Brand                 17  1,198     662   $16,960   4.68      25.62   14.16
-- Drinkware                     11  1,104     550   $15,807   4.37      28.74   14.32
-- Lifestyle                     14    816     460   $13,423   3.71      29.18   16.45
-- Clearance                     31    906     499   $11,476   3.17      23.00   12.67
-- Office                        17  2,075     562    $9,078   2.51      16.15    4.37
-- (uncategorised)              136    594     206    $7,319   2.02      35.53   12.32
-- Google                         4    683     232    $3,115   0.86      13.43    4.56
-- Gift Cards                     3     58      10    $2,475   0.68     247.50   42.67
-- Small Goods                    4    197     159    $1,737   0.48      10.92    8.82
-- Stationery                     8    712     190    $1,532   0.42       8.06    2.15
-- Writing Instruments            5    417     132      $870   0.24       6.59    2.09
-- Notebooks & Journals           3    111      34      $695   0.19      20.44    6.26
-- Electronics Accessories        1     57      41      $579   0.16      14.12   10.16
-- Fun                            1    158      36      $270   0.07       7.50    1.71
-- Black Lives Matter             1      2       2      $104   0.03      52.00   52.00
-- (not set)                      1   null     409      null   null        null    null
-- TOTAL                              22,720          $362,110
-- 396 distinct products across 22 category values
-- → Apparel is 47.42%. $24,713 sits in buckets that name nothing; 409 '(not
--   set)' orders are placeholders


-- ── QUERY 3: LEADING PRODUCT IN EACH CATEGORY ────────────────────────
-- How much of each category rests on one product?

WITH agg AS (
    SELECT
        item_category_clean AS category,
        item_name,
        SUM(quantity)     AS units_sold,
        SUM(item_revenue) AS revenue
    FROM `ga4_analysis.items`
    GROUP BY category, item_name
)
SELECT
    category AS item_category,
    item_name,
    units_sold,
    ROUND(revenue, 2) AS revenue,
    ROUND(100 * SAFE_DIVIDE(revenue,
        SUM(revenue) OVER (PARTITION BY category)), 2) AS pct_of_category_revenue
FROM agg
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY category
    ORDER BY revenue DESC) = 1
ORDER BY revenue DESC;

-- RESULT
-- category                  leading product                        units  revenue  % of cat
-- Apparel                   Google Zip Hoodie F/C                    271  $13,692      7.97
-- Shop by Brand             Super G Unisex Joggers                   289   $8,947     52.75
-- Uncategorized Items       Google Crewneck Sweatshirt Navy          136   $6,204     35.67
-- Drinkware                 Google Canteen Bottle Black              268   $5,303     33.55
-- Bags                      Google Utility BackPack                   53   $5,256     22.03
-- Accessories               Google Campus Bike                       131   $4,352     24.43
-- Lifestyle                 Google Perk Thermal Tumbler              193   $3,236     24.11
-- Campus Collection         Google NYC Campus Zip Hoodie              97   $3,231     16.11
-- New                       Google Heathered Pom Beanie              253   $3,132     12.13
-- Office                    Google Metallic Notebook Set             350   $1,797     19.80
-- Clearance                 Google Hemp Tote                         100   $1,296     11.29
-- Gift Cards                Gift Card- $100.00                        12   $1,200     48.48
-- Google                    Google Laptop and Cell Phone Stickers    412   $1,084     34.80
-- Small Goods               Daddy Works at Google Book                45     $736     42.37
-- Stationery                #IamRemarkable Journal                    89     $633     41.32
-- Electronics Accessories   Google See-No Hear-No Set                 57     $579    100.00
-- (uncategorised)           Google Sherpa Zip Hoodie Charcoal          8     $441      6.03
-- Notebooks & Journals      Google Small Standard Journal Navy        58     $368     52.95
-- Writing Instruments       Google Light Pen Blue                    155     $283     32.53
-- Fun                       Google Mini Kick Ball                    158     $270    100.00
-- Black Lives Matter        BLM Unisex Pullover Hoodie                 2     $104    100.00
-- (not set)                 (not set)                               null     null      null
-- → The same product appears under different categories, so category totals
--   are approximate


-- ── QUERY 4: CATEGORY BY MONTH ───────────────────────────────────────
-- Category mix and unit price by month

SELECT
    item_category_clean                                 AS item_category,
    month,
    SUM(quantity)                                       AS units_sold,
    COUNT(DISTINCT session_id)                          AS orders,
    ROUND(SUM(item_revenue), 2)                         AS revenue,
    ROUND(SAFE_DIVIDE(SUM(item_revenue),
        COUNT(DISTINCT session_id)), 2)                 AS revenue_per_order,
    ROUND(SAFE_DIVIDE(SUM(item_revenue), SUM(quantity)), 2) AS avg_unit_price,
    ROUND(100 * SAFE_DIVIDE(SUM(item_revenue),
        SUM(SUM(item_revenue)) OVER (PARTITION BY month)), 2) AS pct_of_month_revenue
FROM `ga4_analysis.items`
GROUP BY item_category, month
ORDER BY item_category, month;

-- RESULT (six categories shown)
-- category            month     units  orders   revenue  rev/order  unit $  %month
-- Apparel             2020-11   2,427   1,005   $75,070      74.70   30.93   52.02
-- Apparel             2020-12   2,181   1,145   $66,962      58.48   30.70   41.72
-- Apparel             2021-01     839     477   $29,695      62.25   35.39   51.82
-- New                 2020-11     786     331    $9,330      28.19   11.87    6.47
-- New                 2020-12   1,066     454   $13,584      29.92   12.74    8.46
-- New                 2021-01     280     157    $2,899      18.46   10.35    5.06
-- Bags                2020-11     374     156    $7,297      46.78   19.51    5.06
-- Bags                2020-12     520     257   $13,373      52.04   25.72    8.33
-- Bags                2021-01     159     100    $3,190      31.90   20.06    5.57
-- Campus Collection   2020-11     850     275    $7,926      28.82    9.32    5.49
-- Campus Collection   2020-12     998     355    $9,924      27.95    9.94    6.18
-- Campus Collection   2021-01     336     131    $2,211      16.88    6.58    3.86
-- Accessories         2020-11     786     248    $6,402      25.81    8.15    4.44
-- Accessories         2020-12     857     356    $7,589      21.32    8.86    4.73
-- Accessories         2021-01     363     190    $3,824      20.13   10.53    6.67
-- Drinkware           2020-11     422     211    $6,222      29.49   14.74    4.31
-- Drinkware           2020-12     565     254    $7,812      30.76   13.83    4.87
-- Drinkware           2021-01     117      85    $1,773      20.86   15.15    3.09
-- → Apparel falls from 52% to 42% of revenue in December while its unit
--   price holds


-- ── QUERY 5: CATEGORY BY CHANNEL ─────────────────────────────────────
-- Category mix by channel; share uses each channel's full revenue

WITH channel_totals AS (
    SELECT s.channel, SUM(i.item_revenue) AS channel_item_revenue
    FROM `ga4_analysis.items` i
    JOIN `ga4_analysis.sessions` s USING (session_id)
    GROUP BY s.channel
)
SELECT
    s.channel,
    i.item_category_clean                                       AS item_category,
    COUNT(DISTINCT i.session_id)                                AS orders,
    SUM(i.quantity)                                             AS units_sold,
    ROUND(SUM(i.item_revenue), 2)                               AS revenue,
    ROUND(SAFE_DIVIDE(SUM(i.item_revenue),
        COUNT(DISTINCT i.session_id)), 2)                       AS revenue_per_order,
    ROUND(100 * SAFE_DIVIDE(SUM(i.item_revenue),
        MAX(ct.channel_item_revenue)), 2)                       AS pct_of_channel_revenue
FROM `ga4_analysis.items` i
JOIN `ga4_analysis.sessions` s
    USING (session_id)
JOIN channel_totals ct
    ON ct.channel = s.channel
GROUP BY s.channel, item_category
HAVING COUNT(DISTINCT i.session_id) >= 20
ORDER BY s.channel, revenue DESC;

-- RESULT (Apparel row per channel; full output 17 rows Self-Referral, 17 Google
-- Organic, 17 Referral, 12 Direct, 9 Obfuscated, 7 Other, 1 Google Paid)
-- channel          orders  units   revenue  rev/order  % of channel
-- Self-Referral       800  1,737   $55,256      69.07         46.01
-- Google Organic      836  1,637   $52,092      62.31         46.13
-- Referral            566  1,265   $38,659      68.30         51.98
-- Direct              171    346   $11,045      64.59         44.92
-- Other               116    232    $7,158      61.71         51.67
-- Obfuscated          114    186    $6,116      53.65         46.61
-- Google Paid          24     44    $1,401      58.38         44.49
--
-- SECOND AND THIRD CATEGORY BY CHANNEL
-- Self-Referral   Bags $9,380 (54.85/order) · New $9,051 (30.17)
-- Google Organic  New $8,046 (26.38) · Campus Collection $6,889 (29.44)
-- Referral        Bags $4,272 (39.56) · New $4,197 (23.98)
-- Direct          New $2,378 (31.29) · Bags $1,589 (44.14)
-- Other           New $1,016 (30.79) · Campus Collection $938 (22.88)
-- Obfuscated      Bags $1,020 (37.78) · New $957 (22.79)
--
-- (not set) orders: Self-Referral 152 · Google Organic 126 · Referral 81 · Direct 23
-- → Apparel is 44.5-52.0% of every channel's item revenue, so channels
--   sell a similar mix