USE membership_churn_db;
-- =====================================================
-- PHASE 1: DATA EXPLORATION & BASIC SQL (Q1 - Q10)
-- Dataset: Membership_Club_Dataset (MySQL 8.x)
-- =====================================================

-- Q1: Find the total number of customers. (Concepts: COUNT)
SELECT COUNT(*) AS total_customers
FROM Customer;

-- Q2: Find the total number of memberships. (Concepts: COUNT)
SELECT COUNT(*) AS total_memberships
FROM Membership;

-- Q3: Find the total number of customer activities. (Concepts: COUNT)
SELECT COUNT(*) AS total_activities
FROM Customer_Activity;

-- Q4: Find all unique cities where customers belong. (Concepts: DISTINCT)
SELECT DISTINCT City
FROM Customer
ORDER BY City;

-- Q5: Find the number of Active and Inactive customers. (Concepts: GROUP BY)
SELECT
    MembershipStatus,
    COUNT(*) AS customer_count
FROM Customer
GROUP BY MembershipStatus
ORDER BY customer_count DESC;

-- Q6: Calculate the percentage of Active and Inactive customers. (Concepts: GROUP BY, Aggregate)
SELECT
    MembershipStatus,
    COUNT(*) AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage_share
FROM Customer
GROUP BY MembershipStatus
ORDER BY percentage_share DESC;

-- Q7: Find the number of customers in each gender category. (Concepts: GROUP BY)
SELECT
    Gender,
    COUNT(*) AS customer_count
FROM Customer
GROUP BY Gender
ORDER BY customer_count DESC;

-- Q8: Find the average, minimum and maximum customer age. (Concepts: AVG, MIN, MAX)
SELECT
    MIN(Age) AS min_age,
    ROUND(AVG(Age), 2) AS avg_age,
    MAX(Age) AS max_age
FROM Customer;

-- Q9: Find the number of customers in each CustomerType. (Concepts: GROUP BY)
SELECT
    CustomerType,
    COUNT(*) AS customer_count
FROM Customer
GROUP BY CustomerType
ORDER BY customer_count DESC;

-- Q10: Identify duplicate CustomerIDs, MembershipIDs and ActivityIDs. (Concepts: GROUP BY, HAVING)
SELECT 'CustomerID' AS id_type, CustomerID AS id_value, COUNT(*) AS cnt
FROM Customer
GROUP BY CustomerID
HAVING COUNT(*) > 1

UNION ALL

SELECT 'MembershipID', MembershipID, COUNT(*)
FROM Membership
GROUP BY MembershipID
HAVING COUNT(*) > 1

UNION ALL

SELECT 'ActivityID', ActivityID, COUNT(*)
FROM Customer_Activity
GROUP BY ActivityID
HAVING COUNT(*) > 1;
