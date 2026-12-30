-- ============================================================================
-- Phase 2: Customer Churn Analysis (Q11 - Q20)
-- Database: membership_churn_db
-- ============================================================================

USE membership_churn_db;

-- Q11: Calculate the overall customer churn rate.
-- Concepts: COUNT, CASE
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    SUM(CASE WHEN MembershipStatus = 'Active' THEN 1 ELSE 0 END) AS active_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate_pct
FROM Customer;

-- Q12: Calculate churn rate by Gender.
-- Concepts: GROUP BY
SELECT
    Gender,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate_pct
FROM Customer
GROUP BY Gender
ORDER BY churn_rate_pct DESC;

-- Q13: Find which age group has the highest churn rate.
-- Concepts: CASE, GROUP BY
SELECT
    CASE
        WHEN Age < 30 THEN 'Under 30'
        WHEN Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN Age BETWEEN 50 AND 59 THEN '50-59'
        ELSE '60+'
    END AS age_group,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate_pct
FROM Customer
GROUP BY age_group
ORDER BY churn_rate_pct DESC;

-- Q14: Identify cities with the highest number of inactive customers.
-- Concepts: GROUP BY, ORDER BY
SELECT
    City,
    COUNT(*) AS inactive_customers
FROM Customer
WHERE MembershipStatus = 'Inactive'
GROUP BY City
ORDER BY inactive_customers DESC;

-- Q15: Calculate churn rate by State.
-- Concepts: GROUP BY
SELECT
    State,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate_pct
FROM Customer
GROUP BY State
ORDER BY churn_rate_pct DESC;

-- Q16: Compare churn rates between Individual, Family and Corporate customers.
-- Concepts: GROUP BY
SELECT
    CustomerType,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate_pct
FROM Customer
GROUP BY CustomerType
ORDER BY churn_rate_pct DESC;

-- Q17: Find which PreferredContactMode has the highest inactive customer rate.
-- Concepts: GROUP BY
SELECT
    PreferredContactMode,
    COUNT(*) AS total_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS inactive_rate_pct
FROM Customer
GROUP BY PreferredContactMode
ORDER BY inactive_rate_pct DESC;

-- Q18: Compare active and inactive customers according to JoinDate.
-- Concepts: Date functions
SELECT
    DATE_FORMAT(JoinDate, '%Y-%m') AS join_month,
    COUNT(*) AS total_joined,
    SUM(CASE WHEN MembershipStatus = 'Active' THEN 1 ELSE 0 END) AS active_customers,
    SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) AS inactive_customers,
    ROUND(
        SUM(CASE WHEN MembershipStatus = 'Inactive' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS churn_rate_pct
FROM Customer
GROUP BY join_month
ORDER BY join_month;

-- Q19: Find customers who have never renewed their membership.
-- Concepts: JOIN
-- Note: Adjust status/renewal column names if your Membership table uses different labels.
SELECT
    c.CustomerID,
    c.CustomerType,
    c.MembershipStatus,
    COUNT(m.MembershipID) AS membership_count
FROM Customer c
LEFT JOIN Membership m
    ON c.CustomerID = m.CustomerID
GROUP BY c.CustomerID, c.CustomerType, c.MembershipStatus
HAVING COUNT(m.MembershipID) <= 1;

-- Q20: Find customers whose latest membership has been cancelled or not renewed.
-- Concepts: JOIN, Subquery
SELECT
    c.CustomerID,
    c.CustomerType,
    m.MembershipID,
    m.PreviousMembershipID,
    m.StartDate,
    m.EndDate,
    m.MembershipStatus,
    m.RenewalStatus
FROM Customer c
JOIN Membership m
    ON c.CustomerID = m.CustomerID
WHERE m.MembershipID IN (
    SELECT latest_id
    FROM (
        SELECT
            CustomerID,
            SUBSTRING_INDEX(
                GROUP_CONCAT(MembershipID ORDER BY StartDate DESC, MembershipID DESC),
                ',',
                1
            ) AS latest_id
        FROM Membership
        GROUP BY CustomerID
    ) AS latest_memberships
)
AND (
    m.MembershipStatus IN ('Inactive', 'Cancelled', 'Expired')
    OR m.RenewalStatus IN ('Not Renewed', 'Cancelled', 'No', 'Pending')
    OR m.RenewalStatus IS NULL
);
