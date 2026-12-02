-- _build_1_sessions.sql  ·  BUILD 1 of 2
-- Create the sessions table: 4,295,584 events -> 360,129 sessions, one row each
-- Source: bigquery-public-data.ga4_obfuscated_sample_ecommerce

-- ── STATEMENT 1: FUNCTION page_path ──────────────────────────────────
-- URL grouping key: strips host, query string, case and trailing slash

CREATE OR REPLACE FUNCTION `ga4-marketing-analysis.ga4_analysis.page_path`(url STRING) AS (
    RTRIM(
        LOWER(
            REGEXP_REPLACE(
                REGEXP_REPLACE(IFNULL(url, ''), r'^https?://[^/]+', ''),
                r'[?#].*$', '')
        ), '/')
);


-- ── STATEMENT 2: FUNCTION page_label ─────────────────────────────────
-- Readable page name built from page_path, for display only

CREATE OR REPLACE FUNCTION `ga4-marketing-analysis.ga4_analysis.page_label`(url STRING) AS ((
    SELECT
        CASE
            WHEN p = ''                     THEN 'Homepage'
            WHEN p = '/store.html'          THEN 'Store home'
            WHEN p = '/basket.html'         THEN 'Basket'
            WHEN p = '/signin.html'         THEN 'Sign in'
            WHEN p = '/asearch.html'        THEN 'Site search results'
            WHEN p = '/yourinfo.html'       THEN 'Checkout: your information'
            WHEN p = '/payment.html'        THEN 'Checkout: payment'
            WHEN p LIKE '/store-policies/%' THEN CONCAT('Policy: ',
                INITCAP(REPLACE(REGEXP_REPLACE(p, r'^/store-policies/', ''), '-', ' ')))
            ELSE REPLACE(INITCAP(REPLACE(REPLACE(
                REGEXP_REPLACE(p, r'^/(google\+redesign/)?', ''),
                '+', ' '), '/', ' > ')), 'Youtube', 'YouTube')
        END
    FROM (SELECT `ga4-marketing-analysis.ga4_analysis.page_path`(url) AS p)
));


-- ── STATEMENT 3: BUILD THE SESSIONS TABLE ────────────────────────────
-- Session key = user_pseudo_id + ga_session_id. Funnel flags are 1 if
-- the event ever fired in the session. Channel comes from the first
-- non-null source, because session_start carries no source

CREATE OR REPLACE TABLE `ga4-marketing-analysis.ga4_analysis.sessions` AS
WITH events AS (
    SELECT
        CONCAT(user_pseudo_id, '-', CAST((SELECT value.int_value FROM UNNEST(event_params)
            WHERE key = 'ga_session_id') AS STRING)) AS session_id,
        user_pseudo_id,
        PARSE_DATE('%Y%m%d', event_date) AS event_date,
        event_timestamp,
        event_name,
        device.category AS device_category,
        geo.country AS country,
        (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'source') AS source,
        (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'medium') AS medium,
        (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'page_location') AS page_location,
        (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'session_engaged') AS session_engaged,
        (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'engagement_time_msec') AS engagement_msec,
        ecommerce.purchase_revenue_in_usd AS revenue
    FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
    WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),
agg AS (
    SELECT
        session_id,
        ANY_VALUE(user_pseudo_id) AS user_pseudo_id,
        MIN(event_date) AS session_date,
        FORMAT_DATE('%Y-%m', MIN(event_date)) AS session_month,
        COUNT(*) AS total_events,
        COUNTIF(event_name = 'page_view') AS page_views,
        MAX(IF(session_engaged = '1', 1, 0)) AS is_engaged,
        SUM(IFNULL(engagement_msec, 0)) AS total_engagement_msec,
        COUNTIF(event_name = 'user_engagement') AS engagement_events,
        MAX(IF(event_name = 'session_start', 1, 0)) AS has_session_start,
        MAX(IF(event_name = 'first_visit', 1, 0)) AS is_first_visit,
        MAX(IF(event_name = 'view_item', 1, 0)) AS reached_view_item,
        MAX(IF(event_name = 'add_to_cart', 1, 0)) AS reached_cart,
        MAX(IF(event_name = 'begin_checkout', 1, 0)) AS reached_checkout,
        MAX(IF(event_name = 'add_shipping_info', 1, 0)) AS reached_shipping,
        MAX(IF(event_name = 'add_payment_info', 1, 0)) AS reached_payment,
        MAX(IF(event_name = 'purchase', 1, 0)) AS purchased,
        SUM(IF(event_name = 'purchase', IFNULL(revenue, 0), 0)) AS revenue,
        ANY_VALUE(device_category) AS device_category,
        ANY_VALUE(country) AS country,
        ARRAY_AGG(source IGNORE NULLS ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)] AS session_source,
        ARRAY_AGG(medium IGNORE NULLS ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)] AS session_medium,
        ARRAY_AGG(page_location IGNORE NULLS ORDER BY event_timestamp LIMIT 1)[SAFE_OFFSET(0)] AS entry_page
    FROM events
    GROUP BY session_id
)
SELECT
    *,
    CASE
        WHEN session_source IS NULL THEN 'Unknown'
        WHEN session_source = '(data deleted)' THEN 'Obfuscated'
        WHEN session_source LIKE '%google%' AND session_medium = 'cpc' THEN 'Google Paid'
        WHEN session_source LIKE '%google%' AND session_medium = 'organic' THEN 'Google Organic'
        WHEN session_source LIKE '%google%' AND session_medium = 'referral' THEN 'Self-Referral'
        WHEN session_source IN ('(direct)','direct') OR session_medium IN ('(none)','none') THEN 'Direct'
        WHEN session_medium = 'referral' THEN 'Referral'
        ELSE 'Other'
    END AS channel,
    IF(is_first_visit = 1, 'New', 'Returning') AS user_type,
    IF(is_engaged = 0, 1, 0) AS is_bounce_ga4,
    IF(page_views <= 1 AND engagement_events = 0, 1, 0) AS is_bounce_pageview,
    IF(total_engagement_msec < 10000, 1, 0) AS is_bounce_10sec,
    `ga4-marketing-analysis.ga4_analysis.page_path`(entry_page)  AS entry_path,
    `ga4-marketing-analysis.ga4_analysis.page_label`(entry_page) AS entry_page_label
FROM agg;


-- ── STATEMENT 4: VERIFY THE BUILD ────────────────────────────────────
-- Grain, totals, and how many URLs merge into each entry page

SELECT
    COUNT(*)                                        AS rows,
    COUNT(DISTINCT session_id)                      AS distinct_sessions,
    COUNT(DISTINCT user_pseudo_id)                  AS distinct_users,
    COUNTIF(purchased = 1)                          AS purchases,
    ROUND(SUM(revenue), 2)                          AS revenue,
    MIN(session_date)                               AS first_date,
    MAX(session_date)                               AS last_date,
    COUNTIF(entry_path IS NULL OR entry_page_label IS NULL) AS unlabelled_rows
FROM `ga4-marketing-analysis.ga4_analysis.sessions`;

-- 4b. URL variants collapsing
SELECT
    entry_page_label,
    entry_path,
    COUNT(DISTINCT entry_page) AS distinct_urls_collapsed,
    COUNT(*)                   AS sessions
FROM `ga4-marketing-analysis.ga4_analysis.sessions`
GROUP BY entry_page_label, entry_path
ORDER BY sessions DESC
LIMIT 10;

-- RESULT
-- 4a
-- rows      distinct_sessions  distinct_users  purchases   revenue
-- 360,129             360,129         270,154      4,848  $362,165
-- first_date 2020-11-01 · last_date 2021-01-31 · unlabelled_rows 0
--
-- 4b
-- label                             path                              URLs  sessions
-- Homepage                          (empty)                              9   161,673
-- Apparel                           /google+redesign/apparel             1    40,174
-- Shop By Brand > YouTube           /google+redesign/shop+by+brand/…     6    25,300
-- Apparel > Google Dino Game Tee    /google+redesign/apparel/google+…    3    18,793
-- Store home                        /store.html                          3    14,972
-- Apparel > Mens > Mens T Shirts    /google+redesign/apparel/mens/…      3     7,237
-- Lifestyle > Drinkware             /google+redesign/lifestyle/drink…    2     5,746
-- Apparel > Mens                    /google+redesign/apparel/mens        4     5,502
-- Sign in                           /signin.html                         1     4,313
-- Lifestyle > Bags                  /google+redesign/lifestyle/bags      3     4,183
-- → 360,129 rows = 360,129 session_ids, so COUNT(*) counts sessions
--   everywhere
-- → The homepage arrives under 9 URLs; 8 of the 10 largest entry pages
--   merge more than one URL


-- ─────────────────────────────────────────────────────────────────────
-- KNOWN ISSUES (not fixed)
-- Channel: any google.* or googlemerchandisestore referral is Self-Referral,
-- so it also holds analytics.google.com, sites.google.com and similar (8% of
-- its sessions; 02 QUERY 3). Source and medium come from separate ARRAY_AGGs,
-- so on rare sessions they can come from different events.
-- Revenue: repeated purchase events are kept as recorded (00 QUERY 10-11).
-- session_engaged is also stored as an integer on
-- 6-9% of events and this build reads only the string. Fixing it changes
-- every bounce figure, so it needs its own re-run (00 QUERY 7)