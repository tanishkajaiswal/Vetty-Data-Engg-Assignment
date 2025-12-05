
/* 1. Count of purchases per month (excluding refunded purchases)

   Assumption: refund_item IS NOT NULL.

   Approach: Filter out refunded rows and group by year-month derived from purchase_time.

SELECT 
    DATE_FORMAT(purchase_time, '%Y-%m') AS year_month,
    COUNT(*) AS purchase_count
FROM transactions
WHERE refund_item IS NULL
GROUP BY DATE_FORMAT(purchase_time, '%Y-%m')
ORDER BY year_month;



/* 2. Stores with at least 5 orders in October 2020 */

SELECT 
    COUNT(*) AS stores_with_5_orders
FROM (
    SELECT store_id, COUNT(*) AS order_count
    FROM transactions
    WHERE purchase_time >= '2020-10-01'
      AND purchase_time <  '2020-11-01'
    GROUP BY store_id
    HAVING COUNT(*) >= 5
) AS t;



/* 3. Shortest interval (in minutes) from purchase to refund per store

   Assumption: refund_item contains the refund timestamp.

   Insight: This can highlight operational differences across stores. */

SELECT
    store_id,
    MIN(TIMESTAMPDIFF(MINUTE, purchase_time, refund_item)) AS shortest_refund_minutes
FROM transactions
WHERE refund_item IS NOT NULL
GROUP BY store_id;



/* 4. Gross transaction value of each store’s first order */

SELECT t.store_id, t.item_id, t.gross_transaction_value
FROM transactions t
JOIN (
    SELECT store_id, MIN(purchase_time) AS first_order_time
    FROM transactions
    GROUP BY store_id
) x ON t.store_id = x.store_id 
   AND t.purchase_time = x.first_order_time;



/*5. Most popular item buyers purchase on their FIRST order

   Assumption: First order = earliest purchase_time for each buyer.

   Approach: Identify first purchase per buyer, join to items to get item_name then aggregate and pick highest frequency.

   Insight: Useful for identifying entry-level products and merchandising strategy.*/

SELECT 
    it.item_name,
    COUNT(*) AS order_count
FROM (
    SELECT buyer_id, MIN(purchase_time) AS first_time
    FROM transactions
    GROUP BY buyer_id
) fp
JOIN transactions t 
      ON fp.buyer_id = t.buyer_id
     AND fp.first_time = t.purchase_time
JOIN items it 
      ON it.item_id = t.item_id
GROUP BY it.item_name
ORDER BY order_count DESC
LIMIT 1;



/* 6. Refund flag indicating whether refund can be processed

   Important Assumption: Valid refund must occur within 72 hours of purchase.

   Approach: Return 1 (valid) or 0 (invalid).*/

SELECT
    *,
    CASE
        WHEN refund_item IS NOT NULL
         AND TIMESTAMPDIFF(HOUR, purchase_time, refund_item) <= 72
         THEN 1
        ELSE 0
    END AS refund_process_flag
FROM transactions;



/* 7. Rank purchases per buyer and return only their second purchase
      (Ignore refunded orders)

   Approach: Rank by purchase_time and Filter where rank = 2.

   Insight:
   - This identifies repeat customer behavior.*/

SELECT *
FROM (
    SELECT
        t.*,
        ROW_NUMBER() OVER (PARTITION BY buyer_id ORDER BY purchase_time) AS rn
    FROM transactions t
    WHERE refund_item IS NULL
) x
WHERE rn = 2;



/* 8. Second transaction time per buyer (without using MIN/MAX)

   Approach: Same use of ROW_NUMBER. Selecting only rank = 2. */


SELECT buyer_id, purchase_time AS second_transaction_time
FROM (
    SELECT
        buyer_id,
        purchase_time,
        ROW_NUMBER() OVER (PARTITION BY buyer_id ORDER BY purchase_time) AS rn
    FROM transactions
) y
WHERE rn = 2;
