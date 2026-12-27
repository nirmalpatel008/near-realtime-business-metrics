-- DAU and payment success by city.
-- Users and payments are aggregated separately, then joined, so that
-- one payment is counted once no matter how many events a user has.

WITH active AS (
  SELECT
    DATE(e.event_ts) AS metric_date,
    c.region_id,
    COUNT(DISTINCT e.customer_id) AS active_users
  FROM user_events e
  JOIN customers c ON c.customer_id = e.customer_id
  WHERE e.event_type IN ('login', 'payment_initiated', 'purchase_completed')
  GROUP BY DATE(e.event_ts), c.region_id
),
pay AS (
  SELECT
    DATE(p.event_ts) AS metric_date,
    c.region_id,
    COUNT(*) AS payment_attempts,
    SUM(CASE WHEN p.payment_status = 'SUCCESS' THEN 1 ELSE 0 END) AS successful_payments
  FROM payments p
  JOIN customers c ON c.customer_id = p.customer_id
  GROUP BY DATE(p.event_ts), c.region_id
)
SELECT
  a.metric_date,
  r.country,
  r.state,
  r.city,
  a.active_users,
  COALESCE(p.payment_attempts, 0) AS payment_attempts,
  COALESCE(p.successful_payments, 0) AS successful_payments,
  ROUND(p.successful_payments / NULLIF(p.payment_attempts, 0) * 100, 2) AS payment_success_rate_pct
FROM active a
JOIN regions r ON r.region_id = a.region_id
LEFT JOIN pay p
  ON p.metric_date = a.metric_date
 AND p.region_id = a.region_id
ORDER BY a.metric_date, a.active_users DESC;
