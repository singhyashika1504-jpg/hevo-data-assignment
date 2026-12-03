{{ config(materialized='table') }}

WITH customers AS (

    SELECT id, first_name, last_name
    FROM {{ source('hevo_raw', 'raw_customers') }}
    WHERE COALESCE(__HEVO__MARKED_DELETED, FALSE) = FALSE

),

orders AS (

    SELECT id, user_id, order_date
    FROM {{ source('hevo_raw', 'raw_orders') }}
    WHERE COALESCE(__HEVO__MARKED_DELETED, FALSE) = FALSE

),

payments AS (

    SELECT id, order_id, amount
    FROM {{ source('hevo_raw', 'raw_payments') }}
    WHERE COALESCE(__HEVO__MARKED_DELETED, FALSE) = FALSE

),

order_summary AS (

    SELECT
        user_id AS customer_id,
        MIN(order_date) AS first_order,
        MAX(order_date) AS most_recent_order,
        COUNT(DISTINCT id) AS number_of_orders
    FROM orders
    GROUP BY user_id

),

payment_summary AS (

    SELECT
        orders.user_id AS customer_id,
        SUM(payments.amount) AS customer_lifetime_value
    FROM payments
    INNER JOIN orders
        ON payments.order_id = orders.id
    GROUP BY orders.user_id

)

SELECT
    customers.id AS customer_id,
    customers.first_name,
    customers.last_name,
    order_summary.first_order,
    order_summary.most_recent_order,
    COALESCE(order_summary.number_of_orders, 0)
        AS number_of_orders,
    COALESCE(payment_summary.customer_lifetime_value, 0)
        AS customer_lifetime_value
FROM customers
LEFT JOIN order_summary
    ON customers.id = order_summary.customer_id
LEFT JOIN payment_summary
    ON customers.id = payment_summary.customer_id

