-- SQL queries for PesaPap Growth Analytics Assignment

-- Validation Query: Identify transactions occurring before user signup
-- Answers: Verification/Quantification of signup-date anomaly
SELECT 
    t.txn_id,
    t.user_id,
    u.signup_date,
    t.txn_date,
    t.amount
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date < u.signup_date;

-- Question a: Total registered users vs unique active users
-- Answers: Total customer base vs actual transacting base
SELECT 
    (SELECT COUNT(*) FROM users) AS total_registered_users,
    COUNT(DISTINCT t.user_id) AS unique_active_users
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- Question b: Monthly transaction volume (count) and total revenue (sum of amounts)
-- Answers: Performance tracking over months
SELECT 
    strftime('%Y-%m', t.txn_date) AS txn_month,
    COUNT(t.txn_id) AS total_transactions,
    SUM(t.amount) AS total_revenue
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;

-- Question c: Top performing county by transaction count
-- Answers: Regional penetration metrics
SELECT 
    u.county,
    COUNT(t.txn_id) AS transaction_count
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date;
GROUP BY u.county
ORDER BY transaction_count DESC
LIMIT 1;

-- Question d: Preferred product for each acquisition channel
-- Answers: Product preference across acquisition streams
WITH channel_product_counts AS (
    SELECT 
        u.acquisition_channel,
        t.product,
        COUNT(t.txn_id) AS transaction_count,
        ROW_NUMBER() OVER(PARTITION BY u.acquisition_channel ORDER BY COUNT(t.txn_id) DESC) as rn
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY u.acquisition_channel, t.product
)
SELECT 
    acquisition_channel,
    product,
    transaction_count
FROM channel_product_counts
WHERE rn = 1;

-- Question f: User Conversion Rates in Onboarding Flow
-- Answers: Effectiveness of Onboarding flows
SELECT 
    [group],
    COUNT(user_id) AS total_participants,
    SUM(converted) AS total_converted,
    ROUND(AVG(converted) * 100.0, 2) AS conversion_rate_pct
FROM experiment
GROUP BY [group];

-- Question g: Month-over-Month growth in revenue (using CTE, CASE WHEN, and LAG)
-- Answers: Monthly velocity metrics
WITH monthly_revenue AS (
    SELECT 
        strftime('%Y-%m', t.txn_date) AS txn_month,
        SUM(t.amount) AS current_month_revenue
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY txn_month
)
SELECT 
    txn_month,
    current_month_revenue,
    LAG(current_month_revenue, 1) OVER (ORDER BY txn_month) AS previous_month_revenue,
    CASE 
        WHEN LAG(current_month_revenue, 1) OVER (ORDER BY txn_month) IS NULL THEN NULL
        ELSE ROUND(((current_month_revenue - LAG(current_month_revenue, 1) OVER (ORDER BY txn_month)) * 100.0) / LAG(current_month_revenue, 1) OVER (ORDER BY txn_month), 2)
    END AS mom_growth_pct
FROM monthly_revenue
ORDER BY txn_month;

-- Question h: Cohort Retention (comparing Month 1 vs Month 0 using CTE, CASE WHEN, and LAG)
-- Answers: Product stickiness across cohorts
WITH cohort_users AS (
    SELECT 
        user_id,
        strftime('%Y-%m', signup_date) AS cohort_month
    FROM users
),
active_months AS (
    SELECT DISTINCT 
        t.user_id,
        strftime('%Y-%m', t.txn_date) AS active_month
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
),
user_activity AS (
    SELECT 
        c.cohort_month,
        c.user_id,
        a.active_month,
        (CAST(strftime('%Y', a.active_month || '-01') AS INTEGER) - CAST(strftime('%Y', c.cohort_month || '-01') AS INTEGER)) * 12 +
        (CAST(strftime('%m', a.active_month || '-01') AS INTEGER) - CAST(strftime('%m', c.cohort_month || '-01') AS INTEGER)) AS month_number
    FROM cohort_users c
    LEFT JOIN active_months a ON c.user_id = a.user_id
),
cohort_sizes AS (
    SELECT 
        cohort_month,
        COUNT(DISTINCT user_id) AS cohort_size
    FROM cohort_users
    GROUP BY cohort_month
),
retention_counts AS (
    SELECT 
        cohort_month,
        COUNT(DISTINCT CASE WHEN month_number = 0 THEN user_id END) AS month_0_users,
        COUNT(DISTINCT CASE WHEN month_number = 1 THEN user_id END) AS month_1_users
    FROM user_activity
    GROUP BY cohort_month
)
SELECT 
    r.cohort_month,
    s.cohort_size,
    r.month_0_users,
    r.month_1_users,
    ROUND((r.month_0_users * 100.0) / s.cohort_size, 2) AS month_0_retention_pct,
    CASE 
        WHEN r.month_0_users = 0 THEN 0.0
        ELSE ROUND((r.month_1_users * 100.0) / r.month_0_users, 2)
    END AS month_1_retention_pct_of_m0
FROM retention_counts r
JOIN cohort_sizes s ON r.cohort_month = s.cohort_month
ORDER BY r.cohort_month;
