-- ============================================================
-- Games Revenue Metrics (user level)
-- Database: PostgreSQL | Schema: project
-- Output grain: one row per user, game and paid month
-- Aggregations and ratio metrics are calculated in Tableau
-- ============================================================

WITH monthly_revenue AS (

    -- Revenue per user, game and calendar month
    SELECT
        DATE_TRUNC('month', payment_date)::date AS payment_month,
        user_id,
        game_name,
        SUM(revenue_amount_usd) AS revenue

    FROM project.games_payments

    GROUP BY
        payment_month,
        user_id,
        game_name
),

user_monthly_data AS (

    -- Neighbouring months and user attributes for each user-month
    SELECT
        mr.payment_month,
        mr.user_id,
        mr.game_name,
        mr.revenue,

        gpu.language,
        gpu.has_older_device_model,
        gpu.age,

        -- Calendar neighbours, used to detect payment gaps
        (mr.payment_month - INTERVAL '1 month')::date
            AS previous_calendar_month,

        (mr.payment_month + INTERVAL '1 month')::date
            AS next_calendar_month,

        -- Previous and next months in which the user actually paid
        LAG(mr.payment_month) OVER (
            PARTITION BY mr.user_id, mr.game_name
            ORDER BY mr.payment_month
        ) AS previous_paid_month,

        LEAD(mr.payment_month) OVER (
            PARTITION BY mr.user_id, mr.game_name
            ORDER BY mr.payment_month
        ) AS next_paid_month,

        LAG(mr.revenue) OVER (
            PARTITION BY mr.user_id, mr.game_name
            ORDER BY mr.payment_month
        ) AS previous_paid_month_revenue,

        -- Last data month per game: prevents false churn after the data ends
        MAX(mr.payment_month) OVER (
            PARTITION BY mr.game_name
        ) AS last_data_month

    FROM monthly_revenue mr

    LEFT JOIN project.games_paid_users gpu
        ON mr.user_id = gpu.user_id
        AND mr.game_name = gpu.game_name
),

user_metrics AS (

    -- User-level events: new, reactivated, churned, expansion, contraction
    SELECT
        *,

        -- New: first payment of the user
        CASE
            WHEN previous_paid_month IS NULL
            THEN revenue
            ELSE 0
        END AS new_revenue,

        CASE
            WHEN previous_paid_month IS NULL
            THEN 1
            ELSE 0
        END AS new_paid_users,

        -- Reactivated: payment after a gap
        CASE
            WHEN previous_paid_month IS NOT NULL
                 AND previous_paid_month <> previous_calendar_month
            THEN revenue
            ELSE 0
        END AS reactivation_revenue,

        CASE
            WHEN previous_paid_month IS NOT NULL
                 AND previous_paid_month <> previous_calendar_month
            THEN 1
            ELSE 0
        END AS reactivated_users,

        -- Churned: no payment in the next calendar month (within the data range)
        CASE
            WHEN next_calendar_month <= last_data_month
                 AND (
                     next_paid_month IS NULL
                     OR next_paid_month <> next_calendar_month
                 )
            THEN 1
            ELSE 0
        END AS churned_users,

        CASE
            WHEN next_calendar_month <= last_data_month
                 AND (
                     next_paid_month IS NULL
                     OR next_paid_month <> next_calendar_month
                 )
            THEN revenue
            ELSE 0
        END AS churned_revenue,

        -- Churn is assigned to the month after the last payment
        CASE
            WHEN next_calendar_month <= last_data_month
                 AND (
                     next_paid_month IS NULL
                     OR next_paid_month <> next_calendar_month
                 )
            THEN next_calendar_month
            ELSE NULL
        END AS churn_month,

        -- Expansion: higher payment than in the previous consecutive month
        CASE
            WHEN previous_paid_month = previous_calendar_month
                 AND revenue > previous_paid_month_revenue
            THEN revenue - previous_paid_month_revenue
            ELSE 0
        END AS expansion_revenue,

        -- Contraction: lower payment than in the previous consecutive month
        -- (negative value)
        CASE
            WHEN previous_paid_month = previous_calendar_month
                 AND revenue < previous_paid_month_revenue
            THEN revenue - previous_paid_month_revenue
            ELSE 0
        END AS contraction_revenue

    FROM user_monthly_data
)

-- Final table
SELECT
    payment_month,
    user_id,
    game_name,
    language,
    has_older_device_model,
    age,

    revenue,

    new_paid_users,
    new_revenue,

    reactivated_users,
    reactivation_revenue,

    churn_month,
    churned_users,
    churned_revenue,

    expansion_revenue,
    contraction_revenue

FROM user_metrics

ORDER BY
    payment_month,
    game_name,
    user_id;