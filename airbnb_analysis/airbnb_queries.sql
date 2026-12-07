-- =====================================================================
-- NYC AIRBNB PRICE ANALYSIS  |  SQL queries (SQLite dialect)
-- Table: listings  (created from airbnb_clean.csv by airbnb_analysis.py)
-- Columns: id, name, host_id, host_name, neighbourhood_group, neighbourhood,
--   latitude, longitude, room_type, price, minimum_nights, number_of_reviews,
--   last_review, reviews_per_month, calculated_host_listings_count,
--   availability_365, price_tier, host_type, availability_band,
--   min_nights_band, is_price_outlier
-- Each query block starts with "-- Q<number>: title" (the Python script
-- splits on this marker and saves each result to sql_results/).
-- =====================================================================


-- Q1: Market overview (KPIs)
SELECT
    COUNT(*)                                   AS total_listings,
    COUNT(DISTINCT host_id)                    AS total_hosts,
    ROUND(AVG(price), 2)                       AS avg_price,
    MIN(price)                                 AS min_price,
    MAX(price)                                 AS max_price,
    ROUND(AVG(availability_365), 1)            AS avg_availability_days,
    ROUND(AVG(number_of_reviews), 1)           AS avg_reviews
FROM listings;


-- Q2: Price by borough (count, average, min, max, share of market)
SELECT
    neighbourhood_group                        AS borough,
    COUNT(*)                                   AS listings,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_listings,
    ROUND(AVG(price), 2)                       AS avg_price,
    MIN(price)                                 AS min_price,
    MAX(price)                                 AS max_price
FROM listings
GROUP BY neighbourhood_group
ORDER BY avg_price DESC;


-- Q3: Median price by borough (SQLite has no MEDIAN, so use ROW_NUMBER)
WITH ranked AS (
    SELECT
        neighbourhood_group,
        price,
        ROW_NUMBER() OVER (PARTITION BY neighbourhood_group ORDER BY price) AS rn,
        COUNT(*)     OVER (PARTITION BY neighbourhood_group)               AS cnt
    FROM listings
)
SELECT
    neighbourhood_group AS borough,
    AVG(price)          AS median_price
FROM ranked
WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2)
GROUP BY neighbourhood_group
ORDER BY median_price DESC;


-- Q4: Price by room type
SELECT
    room_type,
    COUNT(*)                                   AS listings,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_listings,
    ROUND(AVG(price), 2)                       AS avg_price,
    ROUND(AVG(availability_365), 1)            AS avg_availability
FROM listings
GROUP BY room_type
ORDER BY avg_price DESC;


-- Q5: Average price pivot, borough x room type (CASE WHEN)
SELECT
    neighbourhood_group AS borough,
    ROUND(AVG(CASE WHEN room_type = 'Entire home/apt' THEN price END), 2) AS entire_home,
    ROUND(AVG(CASE WHEN room_type = 'Private room'    THEN price END), 2) AS private_room,
    ROUND(AVG(CASE WHEN room_type = 'Shared room'     THEN price END), 2) AS shared_room
FROM listings
GROUP BY neighbourhood_group
ORDER BY entire_home DESC;


-- Q6: Top 10 most expensive neighbourhoods (at least 30 listings)
SELECT
    neighbourhood,
    neighbourhood_group AS borough,
    COUNT(*)            AS listings,
    ROUND(AVG(price), 2) AS avg_price
FROM listings
GROUP BY neighbourhood, neighbourhood_group
HAVING COUNT(*) >= 30
ORDER BY avg_price DESC
LIMIT 10;


-- Q7: Top 10 cheapest neighbourhoods (at least 30 listings)
SELECT
    neighbourhood,
    neighbourhood_group AS borough,
    COUNT(*)            AS listings,
    ROUND(AVG(price), 2) AS avg_price
FROM listings
GROUP BY neighbourhood, neighbourhood_group
HAVING COUNT(*) >= 30
ORDER BY avg_price ASC
LIMIT 10;


-- Q8: Top 3 neighbourhoods per borough by avg price (RANK + CTE)
WITH hood AS (
    SELECT
        neighbourhood_group AS borough,
        neighbourhood,
        COUNT(*)            AS listings,
        ROUND(AVG(price), 2) AS avg_price
    FROM listings
    GROUP BY neighbourhood_group, neighbourhood
    HAVING COUNT(*) >= 20
),
ranked AS (
    SELECT *,
           RANK() OVER (PARTITION BY borough ORDER BY avg_price DESC) AS price_rank
    FROM hood
)
SELECT borough, price_rank, neighbourhood, listings, avg_price
FROM ranked
WHERE price_rank <= 3
ORDER BY borough, price_rank;


-- Q9: Neighbourhood premium vs its borough average (CTE + JOIN)
WITH borough_avg AS (
    SELECT neighbourhood_group, AVG(price) AS borough_avg_price
    FROM listings
    GROUP BY neighbourhood_group
),
hood_avg AS (
    SELECT neighbourhood_group, neighbourhood,
           COUNT(*) AS listings, AVG(price) AS hood_avg_price
    FROM listings
    GROUP BY neighbourhood_group, neighbourhood
    HAVING COUNT(*) >= 30
)
SELECT
    h.neighbourhood_group AS borough,
    h.neighbourhood,
    h.listings,
    ROUND(h.hood_avg_price, 2)    AS hood_avg_price,
    ROUND(b.borough_avg_price, 2) AS borough_avg_price,
    ROUND(100.0 * (h.hood_avg_price - b.borough_avg_price) / b.borough_avg_price, 1) AS premium_pct
FROM hood_avg h
JOIN borough_avg b ON b.neighbourhood_group = h.neighbourhood_group
ORDER BY premium_pct DESC
LIMIT 15;


-- Q10: Price tier segmentation (share of listings per tier)
SELECT
    price_tier,
    COUNT(*) AS listings,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_listings,
    ROUND(AVG(price), 2) AS avg_price
FROM listings
GROUP BY price_tier
ORDER BY MIN(price);


-- Q11: Price tier mix by borough (% of each borough's listings)
SELECT
    neighbourhood_group AS borough,
    ROUND(100.0 * SUM(CASE WHEN price_tier = 'Budget (<$80)'        THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_budget,
    ROUND(100.0 * SUM(CASE WHEN price_tier = 'Standard ($80-149)'   THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_standard,
    ROUND(100.0 * SUM(CASE WHEN price_tier = 'Premium ($150-299)'   THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_premium,
    ROUND(100.0 * SUM(CASE WHEN price_tier = 'Luxury ($300+)'       THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_luxury
FROM listings
GROUP BY neighbourhood_group
ORDER BY pct_luxury DESC;


-- Q12: Single-listing hosts vs multi-listing (commercial) hosts
SELECT
    host_type,
    COUNT(*)                         AS listings,
    COUNT(DISTINCT host_id)          AS hosts,
    ROUND(AVG(price), 2)             AS avg_price,
    ROUND(AVG(availability_365), 1)  AS avg_availability,
    ROUND(AVG(number_of_reviews), 1) AS avg_reviews
FROM listings
GROUP BY host_type;


-- Q13: Top 10 hosts by number of listings
SELECT
    host_id,
    host_name,
    COUNT(*)                                  AS listings,
    ROUND(AVG(price), 2)                      AS avg_price,
    COUNT(DISTINCT neighbourhood_group)       AS boroughs_covered
FROM listings
GROUP BY host_id, host_name
ORDER BY listings DESC
LIMIT 10;


-- Q14: Price vs availability band
SELECT
    availability_band,
    COUNT(*)             AS listings,
    ROUND(AVG(price), 2) AS avg_price
FROM listings
GROUP BY availability_band
ORDER BY MIN(availability_365);


-- Q15: Price vs minimum-nights policy
SELECT
    min_nights_band,
    COUNT(*)             AS listings,
    ROUND(AVG(price), 2) AS avg_price
FROM listings
GROUP BY min_nights_band
ORDER BY MIN(minimum_nights);


-- Q16: Do cheaper listings get more reviews? (price quartiles with NTILE)
WITH q AS (
    SELECT price, number_of_reviews,
           NTILE(4) OVER (ORDER BY price) AS price_quartile
    FROM listings
)
SELECT
    price_quartile,
    MIN(price)                       AS min_price,
    MAX(price)                       AS max_price,
    ROUND(AVG(number_of_reviews), 1) AS avg_reviews
FROM q
GROUP BY price_quartile
ORDER BY price_quartile;


-- Q17: Listings with no reviews ("inactive") by borough
SELECT
    neighbourhood_group AS borough,
    COUNT(*) AS listings,
    SUM(CASE WHEN number_of_reviews = 0 THEN 1 ELSE 0 END) AS never_reviewed,
    ROUND(100.0 * SUM(CASE WHEN number_of_reviews = 0 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_never_reviewed
FROM listings
GROUP BY neighbourhood_group
ORDER BY pct_never_reviewed DESC;


-- Q18: 15 most expensive listings (outlier review)
SELECT id, name, neighbourhood_group AS borough, neighbourhood,
       room_type, price, minimum_nights, availability_365, number_of_reviews
FROM listings
ORDER BY price DESC
LIMIT 15;
