-- ------------------------------------------------------------
-- Validation: how many transactions happen before the user signed up?
-- ------------------------------------------------------------
SELECT COUNT(*) AS bad_txns,
       COUNT(DISTINCT t.user_id) AS users_affected,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM transactions), 1) AS pct_of_txns
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date < u.signup_date;

-- ------------------------------------------------------------
-- Clean view used by every query below: only transactions on or
-- after the signup date, so no account transacts before it exists
-- ------------------------------------------------------------
CREATE VIEW clean_txns AS
SELECT t.*
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;

-- ------------------------------------------------------------
-- a) What are our headline numbers: total value, transactions,
--    active users and average transaction value?
-- ------------------------------------------------------------
SELECT COUNT(*) AS transactions,
       COUNT(DISTINCT user_id) AS active_users,
       SUM(amount) AS total_value,
       ROUND(AVG(amount), 0) AS avg_txn_value
FROM clean_txns;

-- ------------------------------------------------------------
-- b) Which products bring in the most value, and what share is that?
-- ------------------------------------------------------------
SELECT product,
       COUNT(*) AS transactions,
       SUM(amount) AS total_value,
       ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM clean_txns), 1) AS pct_of_value
FROM clean_txns
GROUP BY product
ORDER BY total_value DESC;

-- ------------------------------------------------------------
-- c) How do the counties compare on active users and value per user?
-- ------------------------------------------------------------
SELECT u.county,
       COUNT(DISTINCT c.user_id) AS active_users,
       SUM(c.amount) AS total_value,
       ROUND(SUM(c.amount) * 1.0 / COUNT(DISTINCT c.user_id), 0) AS value_per_active_user
FROM clean_txns c
JOIN users u ON u.user_id = c.user_id
GROUP BY u.county
ORDER BY total_value DESC;

-- ------------------------------------------------------------
-- d) Who are the ten biggest users by total value?
-- ------------------------------------------------------------
SELECT c.user_id, u.county, u.acquisition_channel,
       COUNT(*) AS transactions,
       SUM(c.amount) AS total_value
FROM clean_txns c
JOIN users u ON u.user_id = c.user_id
GROUP BY c.user_id, u.county, u.acquisition_channel
ORDER BY total_value DESC
LIMIT 10;

-- ------------------------------------------------------------
-- e) Which acquisition channels bring users who actually transact?
--    LEFT JOIN keeps users with no transactions, so they are counted
-- ------------------------------------------------------------
SELECT u.acquisition_channel,
       COUNT(DISTINCT u.user_id) AS signups,
       COUNT(DISTINCT c.user_id) AS active_users,
       ROUND(100.0 * COUNT(DISTINCT c.user_id) / COUNT(DISTINCT u.user_id), 1) AS pct_active,
       COALESCE(SUM(c.amount), 0) AS total_value
FROM users u
LEFT JOIN clean_txns c ON c.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY total_value DESC;

-- ------------------------------------------------------------
-- f) Which products have more than 2,500 transactions? (HAVING
--    filters the groups after they are counted)
-- ------------------------------------------------------------
SELECT product, COUNT(*) AS transactions
FROM clean_txns
GROUP BY product
HAVING COUNT(*) > 2500
ORDER BY transactions DESC;

-- ------------------------------------------------------------
-- g) How is monthly value changing, and is each month growing or
--    falling? (CTE, LAG and CASE WHEN. June stops on the 13th, so
--    it is a partial month.)
-- ------------------------------------------------------------
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date) AS month,
           COUNT(DISTINCT user_id) AS active_users,
           SUM(amount) AS total_value
    FROM clean_txns
    GROUP BY month
)
SELECT month, active_users, total_value,
       LAG(total_value) OVER (ORDER BY month) AS prev_month_value,
       ROUND(100.0 * (total_value - LAG(total_value) OVER (ORDER BY month))
             / LAG(total_value) OVER (ORDER BY month), 1) AS mom_pct,
       CASE WHEN LAG(total_value) OVER (ORDER BY month) IS NULL THEN 'First month'
            WHEN total_value > LAG(total_value) OVER (ORDER BY month) THEN 'Growing'
            ELSE 'Falling' END AS trend
FROM monthly
ORDER BY month;

-- ------------------------------------------------------------
-- h) After a user's first transaction, how quickly do they come
--    back? (CTE, LAG over each user's own transactions, and CASE
--    WHEN to group the gaps in days)
-- ------------------------------------------------------------
WITH gaps AS (
    SELECT user_id, txn_date,
           julianday(txn_date) - julianday(
               LAG(txn_date) OVER (PARTITION BY user_id ORDER BY txn_date, txn_id)
           ) AS days_since_last
    FROM clean_txns
)
SELECT CASE WHEN days_since_last = 0 THEN 'Same day'
            WHEN days_since_last <= 7 THEN '1 to 7 days'
            WHEN days_since_last <= 30 THEN '8 to 30 days'
            ELSE 'Over 30 days' END AS return_gap,
       COUNT(*) AS repeat_transactions,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_repeats
FROM gaps
WHERE days_since_last IS NOT NULL
GROUP BY return_gap
ORDER BY MIN(days_since_last);
