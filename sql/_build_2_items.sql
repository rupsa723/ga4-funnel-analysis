-- _build_2_items.sql  ·  BUILD 2 of 2
-- Create the items table: one row per item per purchase
-- Source: bigquery-public-data.ga4_obfuscated_sample_ecommerce

-- ── STATEMENT 1: BUILD THE ITEMS TABLE ───────────────────────────────
-- Unnest purchase items. Adds item_category_clean (blanks ->
-- '(uncategorised)'), primary_category (the category with most revenue
-- per product) and is_placeholder (no quantity and no revenue)

CREATE OR REPLACE TABLE `ga4-marketing-analysis.ga4_analysis.items` AS
WITH raw AS (
    SELECT
        CONCAT(user_pseudo_id, '-', CAST((SELECT value.int_value FROM UNNEST(event_params)
            WHERE key = 'ga_session_id') AS STRING)) AS session_id,
        PARSE_DATE('%Y%m%d', event_date) AS event_date,
        FORMAT_DATE('%Y-%m', PARSE_DATE('%Y%m%d', event_date)) AS month,
        item.item_name,
        item.item_category,
        item.price_in_usd AS item_price,
        item.quantity,
        item.item_revenue_in_usd AS item_revenue
    FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`,
        UNNEST(items) AS item
    WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
      AND event_name = 'purchase'
),
category_totals AS (
    SELECT
        item_name,
        IFNULL(NULLIF(item_category, ''), '(uncategorised)') AS category,
        SUM(item_revenue) AS category_revenue
    FROM raw
    WHERE item_revenue IS NOT NULL
    GROUP BY item_name, category
),
primary_category AS (
    SELECT
        item_name,
        category AS primary_category
    FROM category_totals
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY item_name
        ORDER BY category_revenue DESC, category) = 1
)
SELECT
    r.session_id,
    r.event_date,
    r.month,
    r.item_name,
    r.item_category,
    IFNULL(NULLIF(r.item_category, ''), '(uncategorised)')  AS item_category_clean,
    p.primary_category,
    r.item_price,
    r.quantity,
    r.item_revenue,
    (r.quantity IS NULL AND r.item_revenue IS NULL)         AS is_placeholder
FROM raw r
LEFT JOIN primary_category p
    USING (item_name);


-- ── STATEMENT 2: VERIFY THE BUILD ────────────────────────────────────
-- Totals, and how many products carry more than one category

SELECT
    COUNT(*)                                     AS item_rows,
    COUNT(DISTINCT session_id)                   AS sessions_with_items,
    COUNT(DISTINCT item_name)                    AS distinct_products,
    COUNT(DISTINCT item_category_clean)          AS distinct_categories,
    COUNTIF(is_placeholder)                      AS placeholder_rows,
    SUM(quantity)                                AS units_sold,
    ROUND(SUM(item_revenue), 2)                  AS item_revenue,
    (SELECT ROUND(SUM(revenue), 2)
     FROM `ga4-marketing-analysis.ga4_analysis.sessions`) AS session_revenue
FROM `ga4-marketing-analysis.ga4_analysis.items`;

-- 2b. How unstable item_category is
SELECT
    item_name,
    ANY_VALUE(primary_category)                  AS primary_category,
    COUNT(DISTINCT item_category_clean)          AS categories_seen,
    ROUND(SUM(item_revenue), 2)                  AS revenue
FROM `ga4-marketing-analysis.ga4_analysis.items`
WHERE NOT is_placeholder
GROUP BY item_name
HAVING COUNT(DISTINCT item_category_clean) > 1
ORDER BY revenue DESC
LIMIT 20;

-- RESULT
-- 2a
-- item_rows                16,003
-- sessions_with_items       4,846
-- distinct_products           396
-- distinct_categories          22
-- placeholder_rows            448
-- units_sold               22,720
-- item_revenue           $362,110
-- session_revenue        $362,165
--
-- 2b (top 10 of the products with 2+ categories, by revenue)
-- product                              primary_category      cats   revenue
-- Google Zip Hoodie F/C                Apparel                  2   $13,788
-- Google Crewneck Sweatshirt Navy      Uncategorized Items      3   $10,714
-- Google Badge Heavyweight Pullover    Apparel                  2    $9,712
-- Super G Unisex Joggers               Shop by Brand            3    $9,529
-- Google Crewneck Sweatshirt Green     Apparel                  2    $8,382
-- Google Sherpa Zip Hoodie Charcoal    Apparel                  2    $6,397
-- Android Iconic Crewneck Sweatshirt   Apparel                  2    $5,159
-- Google Crewneck Sweatshirt Grey      Uncategorized Items      3    $4,499
-- Google Navy Speckled Tee             Apparel                  2    $4,440
-- Google Red Speckled Tee              Apparel                  2    $4,428
-- → Items revenue $362,110 vs sessions $362,165: the two tables agree to
--   $55
-- → 448 placeholder rows; 140 of 396 products appear under more than one
--   category (2c)

-- 2c. How many products carry more than one category
SELECT
    COUNT(*) AS products_with_2plus_categories,
    (SELECT COUNT(DISTINCT item_name) FROM `ga4-marketing-analysis.ga4_analysis.items`) AS all_products
FROM (
    SELECT item_name
    FROM `ga4-marketing-analysis.ga4_analysis.items`
    WHERE NOT is_placeholder
    GROUP BY item_name
    HAVING COUNT(DISTINCT item_category_clean) > 1
);

-- RESULT
-- products_with_2plus_categories   140
-- all_products                     396


-- ─────────────────────────────────────────────────────────────────────
-- Purchases only: abandoned carts have no item rows.