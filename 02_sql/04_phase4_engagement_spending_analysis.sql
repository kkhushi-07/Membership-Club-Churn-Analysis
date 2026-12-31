-- ============================================================================
-- Phase 4: Customer Engagement & Spending Analysis (Q31 - Q42)
-- Database: membership_churn_db
-- ============================================================================

USE membership_churn_db;

-- Q31: Calculate the total activities performed by each customer.
-- Concepts: JOIN, GROUP BY
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    COUNT(a.ActivityID) AS total_activities
FROM Customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
ORDER BY total_activities DESC;

-- Q32: Find customers who have never used any club service.
-- Concepts: LEFT JOIN
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus
FROM Customer c
LEFT JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
WHERE a.ActivityID IS NULL;

-- Q33: Calculate total spending by each customer.
-- Concepts: SUM
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    SUM(a.AmountSpent_INR) AS total_spent_inr
FROM Customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
ORDER BY total_spent_inr DESC;

-- Q34: Compare average customer spending between active and inactive customers.
-- Concepts: JOIN, AVG
SELECT
    c.MembershipStatus,
    COUNT(DISTINCT c.CustomerID) AS total_customers,
    ROUND(AVG(a.AmountSpent_INR), 2) AS avg_spend_per_activity_inr,
    ROUND(SUM(a.AmountSpent_INR) / COUNT(DISTINCT c.CustomerID), 2) AS avg_total_spend_per_customer_inr
FROM Customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
GROUP BY c.MembershipStatus;

-- Q35: Find the most frequently used ActivityType (Dining or Stay).
-- Concepts: GROUP BY
SELECT
    ActivityType,
    COUNT(*) AS usage_count,
    SUM(AmountSpent_INR) AS total_revenue_inr
FROM customer_activity
GROUP BY ActivityType
ORDER BY usage_count DESC;

-- Q36: Calculate total spending on Dining and Stay separately.
-- Concepts: CASE, SUM
SELECT
    SUM(CASE WHEN ActivityType = 'Dining' THEN AmountSpent_INR ELSE 0 END) AS dining_spending_inr,
    SUM(CASE WHEN ActivityType = 'Stay' THEN AmountSpent_INR ELSE 0 END) AS stay_spending_inr,
    SUM(AmountSpent_INR) AS total_spending_inr
FROM customer_activity;

-- Q37: Find average SatisfactionRating for active and inactive customers.
-- Concepts: AVG, JOIN
SELECT
    c.MembershipStatus,
    COUNT(a.SatisfactionRating_1to5) AS rated_activities,
    ROUND(AVG(a.SatisfactionRating_1to5), 2) AS avg_satisfaction_rating
FROM Customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
WHERE a.SatisfactionRating_1to5 IS NOT NULL
GROUP BY c.MembershipStatus;

-- Q38: Identify customers with satisfaction ratings below 3.
-- Concepts: WHERE, JOIN
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    a.ActivityID,
    a.ActivityType,
    a.ActivityDate,
    a.SatisfactionRating_1to5
FROM Customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
WHERE a.SatisfactionRating_1to5 < 3
ORDER BY a.SatisfactionRating_1to5 ASC, a.ActivityDate DESC;

-- Q39: Find the most popular BookingChannel.
-- Concepts: GROUP BY
SELECT
    BookingChannel,
    COUNT(*) AS total_bookings,
    SUM(AmountSpent_INR) AS total_revenue_inr
FROM customer_activity
GROUP BY BookingChannel
ORDER BY total_bookings DESC;

-- Q40: Find customers with high spending but inactive membership status.
-- Concepts: JOIN, HAVING
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    COUNT(a.ActivityID) AS total_activities,
    SUM(a.AmountSpent_INR) AS total_spent_inr
FROM Customer c
JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
WHERE c.MembershipStatus = 'Inactive'
GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
HAVING SUM(a.AmountSpent_INR) > (
    SELECT AVG(customer_total)
    FROM (
        SELECT SUM(AmountSpent_INR) AS customer_total
        FROM customer_activity
        GROUP BY CustomerID
    ) AS avg_spend_sub
)
ORDER BY total_spent_inr DESC;

-- Q41: Identify inactive customers who had very low engagement.
-- Concepts: CTE, JOIN
WITH CustomerEngagement AS (
    SELECT
        CustomerID,
        COUNT(ActivityID) AS total_activities,
        SUM(AmountSpent_INR) AS total_spent_inr
    FROM customer_activity
    GROUP BY CustomerID
)
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    COALESCE(ce.total_activities, 0) AS total_activities,
    COALESCE(ce.total_spent_inr, 0) AS total_spent_inr
FROM Customer c
LEFT JOIN CustomerEngagement ce
    ON c.CustomerID = ce.CustomerID
WHERE c.MembershipStatus = 'Inactive'
  AND COALESCE(ce.total_activities, 0) <= 5
ORDER BY total_activities ASC, total_spent_inr ASC;

-- Q42: Calculate each customer's last recorded ActivityDate.
-- Concepts: MAX, GROUP BY
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    MAX(a.ActivityDate) AS last_activity_date
FROM Customer c
LEFT JOIN customer_activity a
    ON c.CustomerID = a.CustomerID
GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
ORDER BY last_activity_date DESC;
