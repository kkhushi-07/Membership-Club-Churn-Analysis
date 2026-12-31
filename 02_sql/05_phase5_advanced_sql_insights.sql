-- ============================================================================
-- Phase 5: Advanced SQL & Business Insights (Q43 - Q54)
-- Database: membership_churn_db
-- ============================================================================

USE membership_churn_db;

-- Q43: Find the latest membership record for every customer.
-- Concepts: ROW_NUMBER
WITH RankedMemberships AS (
    SELECT
        m.*,
        ROW_NUMBER() OVER (
            PARTITION BY m.CustomerID
            ORDER BY m.EndDate DESC, m.StartDate DESC, m.MembershipID DESC
        ) AS rn
    FROM membership m
)
SELECT
    c.CustomerID,
    c.CustomerType,
    c.City,
    c.State,
    c.MembershipStatus AS current_customer_status,
    rm.MembershipID,
    rm.PreviousMembershipID,
    rm.MembershipPlan,
    rm.ProductPurchased,
    rm.PurchaseDate,
    rm.StartDate,
    rm.EndDate,
    rm.AmountPaid_INR,
    rm.MembershipStatus AS membership_record_status,
    rm.RenewalStatus
FROM customer c
LEFT JOIN RankedMemberships rm
    ON c.CustomerID = rm.CustomerID
   AND rm.rn = 1
ORDER BY c.CustomerID;

-- Q44: Find customers who have renewed at least once but are currently inactive.
-- Concepts: CTE, Window Function
WITH MembershipHistory AS (
    SELECT
        CustomerID,
        MembershipID,
        PreviousMembershipID,
        MembershipPlan,
        StartDate,
        EndDate,
        RenewalStatus,
        COUNT(*) OVER (PARTITION BY CustomerID) AS total_membership_records,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY EndDate DESC, StartDate DESC, MembershipID DESC
        ) AS rn_latest
    FROM membership
)
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    mh.MembershipPlan AS latest_plan,
    mh.total_membership_records,
    mh.RenewalStatus AS latest_renewal_status,
    mh.StartDate AS latest_start_date,
    mh.EndDate AS latest_end_date
FROM customer c
JOIN MembershipHistory mh
    ON c.CustomerID = mh.CustomerID
WHERE c.MembershipStatus = 'Inactive'
  AND mh.rn_latest = 1
  AND (mh.total_membership_records > 1 OR mh.PreviousMembershipID IS NOT NULL)
ORDER BY mh.total_membership_records DESC, mh.EndDate DESC;

-- Q45: Calculate the time gap between consecutive membership purchases.
-- Concepts: LAG, DATEDIFF
SELECT
    CustomerID,
    MembershipID,
    MembershipPlan,
    PurchaseDate,
    StartDate,
    LAG(PurchaseDate) OVER (
        PARTITION BY CustomerID
        ORDER BY PurchaseDate ASC, StartDate ASC, MembershipID ASC
    ) AS prev_purchase_date,
    DATEDIFF(
        PurchaseDate,
        LAG(PurchaseDate) OVER (
            PARTITION BY CustomerID
            ORDER BY PurchaseDate ASC, StartDate ASC, MembershipID ASC
        )
    ) AS days_since_prev_purchase
FROM membership
ORDER BY CustomerID, PurchaseDate, StartDate;

-- Q46: Calculate churn rate by MembershipPlan and CustomerType together.
-- Concepts: Multiple GROUP BY
SELECT
    m.MembershipPlan,
    c.CustomerType,
    COUNT(DISTINCT c.CustomerID) AS total_customers,
    SUM(CASE WHEN c.MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        100.0 * SUM(CASE WHEN c.MembershipStatus = 'Inactive' THEN 1 ELSE 0 END)
        / NULLIF(COUNT(DISTINCT c.CustomerID), 0),
        2
    ) AS churn_rate_pct
FROM customer c
JOIN membership m
    ON c.CustomerID = m.CustomerID
GROUP BY m.MembershipPlan, c.CustomerType
ORDER BY churn_rate_pct DESC, total_customers DESC;

-- Q47: Find the top 10 customers based on total spending.
-- Concepts: ORDER BY, LIMIT
SELECT
    c.CustomerID,
    c.CustomerType,
    c.City,
    c.MembershipStatus,
    COUNT(a.ActivityID) AS total_activities,
    ROUND(SUM(a.AmountSpent_INR), 2) AS total_spent_inr
FROM customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
GROUP BY c.CustomerID, c.CustomerType, c.City, c.MembershipStatus
ORDER BY total_spent_inr DESC
LIMIT 10;

-- Q48: Rank membership plans by total revenue.
-- Concepts: RANK
WITH PlanFees AS (
    SELECT
        MembershipPlan,
        COALESCE(SUM(AmountPaid_INR), 0) AS membership_revenue_inr
    FROM membership
    GROUP BY MembershipPlan
),
PlanActivity AS (
    SELECT
        m.MembershipPlan,
        COALESCE(SUM(a.AmountSpent_INR), 0) AS activity_revenue_inr
    FROM membership m
    LEFT JOIN customer_activity a
        ON m.MembershipID = a.MembershipID
    GROUP BY m.MembershipPlan
)
SELECT
    pf.MembershipPlan,
    ROUND(pf.membership_revenue_inr, 2) AS membership_revenue_inr,
    ROUND(COALESCE(pa.activity_revenue_inr, 0), 2) AS activity_revenue_inr,
    ROUND(pf.membership_revenue_inr + COALESCE(pa.activity_revenue_inr, 0), 2) AS total_revenue_inr,
    RANK() OVER (
        ORDER BY (pf.membership_revenue_inr + COALESCE(pa.activity_revenue_inr, 0)) DESC
    ) AS revenue_rank
FROM PlanFees pf
LEFT JOIN PlanActivity pa
    ON pf.MembershipPlan = pa.MembershipPlan
ORDER BY revenue_rank;

-- Q49: Identify customers whose last activity occurred long before their membership ended.
-- Concepts: CTE, DATEDIFF
WITH LatestMembership AS (
    SELECT
        CustomerID,
        MembershipID,
        MembershipPlan,
        EndDate,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY EndDate DESC, StartDate DESC, MembershipID DESC
        ) AS rn
    FROM membership
),
LastActivity AS (
    SELECT
        CustomerID,
        MAX(ActivityDate) AS last_activity_date
    FROM customer_activity
    GROUP BY CustomerID
)
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    lm.MembershipPlan,
    la.last_activity_date,
    lm.EndDate AS membership_end_date,
    DATEDIFF(lm.EndDate, la.last_activity_date) AS days_gap_before_end
FROM customer c
JOIN LatestMembership lm
    ON c.CustomerID = lm.CustomerID
   AND lm.rn = 1
LEFT JOIN LastActivity la
    ON c.CustomerID = la.CustomerID
WHERE la.last_activity_date IS NOT NULL
  AND DATEDIFF(lm.EndDate, la.last_activity_date) >= 90
ORDER BY days_gap_before_end DESC;

-- Q50: Calculate customer activity frequency and total spending to segment customers.
-- Concepts: CTE, CASE
WITH CustomerMetrics AS (
    SELECT
        c.CustomerID,
        c.CustomerType,
        c.MembershipStatus,
        COUNT(a.ActivityID) AS total_activities,
        COALESCE(SUM(a.AmountSpent_INR), 0) AS total_spent_inr
    FROM customer c
    LEFT JOIN customer_activity a
        ON c.CustomerID = a.CustomerID
    GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
)
SELECT
    CustomerID,
    CustomerType,
    MembershipStatus,
    total_activities,
    ROUND(total_spent_inr, 2) AS total_spent_inr,
    CASE
        WHEN total_activities = 0 THEN 'Dormant / Unactivated'
        WHEN total_activities >= 50 AND total_spent_inr >= 1000000 THEN 'VIP Champion'
        WHEN total_activities >= 25 OR total_spent_inr >= 400000 THEN 'Core Engaged'
        ELSE 'Low Engagement'
    END AS customer_segment
FROM CustomerMetrics
ORDER BY total_spent_inr DESC;

-- Q51: Analyse customer churn by joining month or quarter.
-- Concepts: DATE_FORMAT, GROUP BY
SELECT
    DATE_FORMAT(c.JoinDate, '%Y-%m') AS join_month,
    CONCAT('Q', QUARTER(c.JoinDate), '-', YEAR(c.JoinDate)) AS join_quarter,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN c.MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        100.0 * SUM(CASE WHEN c.MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS churn_rate_pct
FROM customer c
GROUP BY
    DATE_FORMAT(c.JoinDate, '%Y-%m'),
    CONCAT('Q', QUARTER(c.JoinDate), '-', YEAR(c.JoinDate))
ORDER BY join_month;

-- Q52: Identify high-value customers who became inactive.
-- Concepts: JOIN, CTE
WITH CustomerSpend AS (
    SELECT
        c.CustomerID,
        c.CustomerType,
        c.MembershipStatus,
        COUNT(a.ActivityID) AS total_activities,
        COALESCE(SUM(a.AmountSpent_INR), 0) AS total_spent_inr
    FROM customer c
    LEFT JOIN customer_activity a
        ON c.CustomerID = a.CustomerID
    GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
),
Threshold AS (
    SELECT AVG(total_spent_inr) AS avg_spend
    FROM CustomerSpend
)
SELECT
    cs.CustomerID,
    cs.CustomerType,
    cs.MembershipStatus,
    cs.total_activities,
    ROUND(cs.total_spent_inr, 2) AS total_spent_inr
FROM CustomerSpend cs
CROSS JOIN Threshold t
WHERE cs.MembershipStatus = 'Inactive'
  AND cs.total_spent_inr > t.avg_spend
ORDER BY cs.total_spent_inr DESC;

-- Q53: Compare customer satisfaction, spending and activity levels across churn groups.
-- Concepts: Multiple JOINs, Aggregations
WITH ActivityAgg AS (
    SELECT
        CustomerID,
        COUNT(ActivityID) AS activity_count,
        SUM(AmountSpent_INR) AS total_spend_inr,
        AVG(SatisfactionRating_1to5) AS avg_rating
    FROM customer_activity
    GROUP BY CustomerID
),
MembershipAgg AS (
    SELECT
        CustomerID,
        COUNT(MembershipID) AS membership_count,
        SUM(AmountPaid_INR) AS total_paid_inr
    FROM membership
    GROUP BY CustomerID
)
SELECT
    c.MembershipStatus AS churn_group,
    COUNT(DISTINCT c.CustomerID) AS customers,
    ROUND(AVG(COALESCE(aa.activity_count, 0)), 2) AS avg_activities,
    ROUND(AVG(COALESCE(aa.total_spend_inr, 0)), 2) AS avg_activity_spend_inr,
    ROUND(AVG(COALESCE(ma.total_paid_inr, 0)), 2) AS avg_membership_paid_inr,
    ROUND(AVG(aa.avg_rating), 2) AS avg_satisfaction_rating,
    ROUND(AVG(COALESCE(ma.membership_count, 0)), 2) AS avg_memberships
FROM customer c
LEFT JOIN ActivityAgg aa
    ON c.CustomerID = aa.CustomerID
LEFT JOIN MembershipAgg ma
    ON c.CustomerID = ma.CustomerID
GROUP BY c.MembershipStatus
ORDER BY churn_group;

-- Q54: Create a customer-level churn analysis report using all three tables.
-- Concepts: CTE, JOIN, CASE, Aggregation
WITH LatestMembership AS (
    SELECT
        CustomerID,
        MembershipPlan,
        StartDate,
        EndDate,
        RenewalStatus,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY EndDate DESC, StartDate DESC, MembershipID DESC
        ) AS rn
    FROM membership
),
ActivitySummary AS (
    SELECT
        CustomerID,
        COUNT(ActivityID) AS total_activities,
        COALESCE(SUM(AmountSpent_INR), 0) AS total_spent_inr,
        ROUND(AVG(SatisfactionRating_1to5), 2) AS avg_rating,
        MAX(ActivityDate) AS last_activity_date
    FROM customer_activity
    GROUP BY CustomerID
)
SELECT
    c.CustomerID,
    c.CustomerType,
    c.City,
    c.JoinDate,
    c.MembershipStatus,
    lm.MembershipPlan AS latest_plan,
    lm.RenewalStatus AS latest_renewal_status,
    lm.EndDate AS latest_end_date,
    COALESCE(a.total_activities, 0) AS total_activities,
    ROUND(COALESCE(a.total_spent_inr, 0), 2) AS total_spent_inr,
    a.avg_rating,
    a.last_activity_date,
    CASE
        WHEN c.MembershipStatus = 'Inactive' AND COALESCE(a.total_spent_inr, 0) >= 500000 THEN 'High-Value Win-Back'
        WHEN c.MembershipStatus = 'Inactive' AND COALESCE(a.total_activities, 0) <= 5 THEN 'Low-Engagement Churned'
        WHEN c.MembershipStatus = 'Inactive' THEN 'Standard Churned'
        WHEN a.total_activities IS NULL OR a.avg_rating < 3 THEN 'Active At-Risk'
        ELSE 'Healthy Active'
    END AS churn_risk_segment
FROM customer c
LEFT JOIN LatestMembership lm
    ON c.CustomerID = lm.CustomerID
   AND lm.rn = 1
LEFT JOIN ActivitySummary a
    ON c.CustomerID = a.CustomerID
ORDER BY total_spent_inr DESC;
