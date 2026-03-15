USE olist;



/*  1. how recently did the customer last order? (days since last order)
    2. How many unique orders per customer?
    3. 3.Total amount spent per customer? */

WITH rfm AS(
    SELECT 
        c.customer_unique_id,
        DATEDIFF(day, MAX(o.order_purchase_timestamp), '2018-10-17') AS recency,
        COUNT(DISTINCT(o.order_id)) AS frequency,
        SUM(p.payment_value) AS monetary
    FROM 
        dbo.olist_orders_dataset o
    JOIN 
        dbo.olist_customers_dataset c
    ON 
        c.customer_id = o.customer_id
    JOIN 
        dbo.olist_order_payments_dataset p
    ON
        p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
/* 1. Average review score per customer */
reviews AS (
    SELECT 
        c.customer_unique_id,
        AVG(r.review_score) AS avg_review_score
    FROM dbo.olist_orders_dataset o
    JOIN dbo.olist_order_reviews_dataset r
    ON o.order_id = r.order_id
    JOIN dbo.olist_customers_dataset c
    ON o.customer_id=c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

/*2.Average delivery delay per customer */
delivery AS (
    SELECT 
        c.customer_unique_id,
        AVG(DATEDIFF(day,o.order_delivered_customer_date,o.order_estimated_delivery_date)) AS delivery_delay 
    FROM dbo.olist_orders_dataset o
    JOIN dbo.olist_customers_dataset c
    ON o.customer_id=c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

/* 3.Most purchased product category per customer */
ranked AS(
SELECT 
    c.customer_unique_id,
    t.column1 AS category,
    COUNT(i.order_id) AS purchase_count,
    ROW_NUMBER() OVER
        (PARTITION BY customer_unique_id ORDER BY  COUNT(i.order_id) DESC) AS rn
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_items_dataset i ON o.order_id = i.order_id
JOIN olist_products_dataset p ON i.product_id = p.product_id
JOIN product_category_name_translation t ON p.product_category_name = t.column1
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id, t.column1
),

top_category AS 
(SELECT customer_unique_id, category AS top_category
FROM ranked
WHERE rn = 1
),

/* 4. Average freight value per customer */
freight AS (
SELECT 
    c.customer_unique_id,
    AVG(o.freight_value) AS avg_freight
FROM olist_customers_dataset c
JOIN olist_orders_dataset rd
ON c.customer_id=rd.customer_id
JOIN olist_order_items_dataset o ON rd.order_id = o.order_id
WHERE rd.order_status='delivered'
GROUP BY c.customer_unique_id
)

SELECT 
    r.customer_unique_id,
    r.recency,
    r.frequency,
    r.monetary,
    rv.avg_review_score,
    d.delivery_delay,
    tc.top_category,
    f.avg_freight
INTO customer_features_table
FROM rfm r
LEFT JOIN reviews rv ON r.customer_unique_id = rv.customer_unique_id
LEFT JOIN delivery d ON r.customer_unique_id = d.customer_unique_id
LEFT JOIN top_category tc ON r.customer_unique_id = tc.customer_unique_id
LEFT JOIN freight f ON r.customer_unique_id = f.customer_unique_id

SELECT TOP 5 * FROM customer_features_table

