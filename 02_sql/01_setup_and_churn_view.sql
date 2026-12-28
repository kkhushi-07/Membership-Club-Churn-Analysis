CREATE DATABASE IF NOT EXISTS membership_churn_db;

USE membership_churn_db;

DROP TABLE IF EXISTS customer;

CREATE TABLE customer (
    CustomerID VARCHAR(20) PRIMARY KEY,
    Gender VARCHAR(15),
    DOB VARCHAR(20),
    Age INT,
    City VARCHAR(60),
    State VARCHAR(60),
    CustomerType VARCHAR(30),
    JoinDate VARCHAR(20),
    MembershipStatus VARCHAR(20),
    PreferredContactMode VARCHAR(30)
);
USE membership_churn_db;

SET SQL_SAFE_UPDATES = 0;

UPDATE customer
SET
    DOB = STR_TO_DATE(DOB, '%d-%b-%Y'),
    JoinDate = STR_TO_DATE(JoinDate, '%d-%b-%Y');

ALTER TABLE customer
    MODIFY DOB DATE,
    MODIFY JoinDate DATE;

SET SQL_SAFE_UPDATES = 1;

SELECT COUNT(*) AS total_customers, MIN(JoinDate) AS earliest_join, MAX(JoinDate) AS latest_join
FROM customer;


USE membership_churn_db;

CREATE TABLE membership (
    MembershipID VARCHAR(20) PRIMARY KEY,
    CustomerID VARCHAR(20) NOT NULL,
    PreviousMembershipID VARCHAR(20) NULL,
    MembershipPlan VARCHAR(20),
    ProductPurchased VARCHAR(100),
    PurchaseDate VARCHAR(20),
    StartDate VARCHAR(20),
    EndDate VARCHAR(20),
    DurationMonths INT,
    AmountPaid_INR INT,
    PaymentMode VARCHAR(30),
    SalesChannel VARCHAR(40),
    MembershipStatus VARCHAR(20),
    RenewalStatus VARCHAR(30),
    CONSTRAINT fk_mem_customer FOREIGN KEY (CustomerID) REFERENCES customer(CustomerID)
);


USE membership_churn_db;

SET SQL_SAFE_UPDATES = 0;

UPDATE membership
SET
    PurchaseDate = STR_TO_DATE(PurchaseDate, '%d-%b-%Y'),
    StartDate    = STR_TO_DATE(StartDate, '%d-%b-%Y'),
    EndDate      = STR_TO_DATE(EndDate, '%d-%b-%Y');

ALTER TABLE membership
    MODIFY PurchaseDate DATE,
    MODIFY StartDate DATE,
    MODIFY EndDate DATE;

SET SQL_SAFE_UPDATES = 1;

SELECT COUNT(*) AS total_memberships FROM membership;


USE membership_churn_db;

CREATE TABLE customer_activity (
    ActivityID VARCHAR(20) PRIMARY KEY,
    MembershipID VARCHAR(20) NOT NULL,
    CustomerID VARCHAR(20) NOT NULL,
    ActivityDate VARCHAR(20),
    ActivityType VARCHAR(40),
    Channel VARCHAR(30),
    DurationMinutes INT,
    EngagementScore DECIMAL(5,2),
    SatisfactionRating DECIMAL(3,1),
    CONSTRAINT fk_act_membership FOREIGN KEY (MembershipID) REFERENCES membership(MembershipID),
    CONSTRAINT fk_act_customer FOREIGN KEY (CustomerID) REFERENCES customer(CustomerID)
);


USE membership_churn_db;

DROP TABLE IF EXISTS customer_activity;

CREATE TABLE customer_activity (
    ActivityID VARCHAR(20) PRIMARY KEY,
    CustomerID VARCHAR(20) NOT NULL,
    MembershipID VARCHAR(20) NOT NULL,
    ActivityType VARCHAR(40),
    ActivityDate VARCHAR(20),
    VenueName VARCHAR(100),
    DetailLabel VARCHAR(60),
    DetailQty INT,
    AmountSpent DECIMAL(10,2),
    BookingChannel VARCHAR(40),
    CONSTRAINT fk_act_customer FOREIGN KEY (CustomerID) REFERENCES customer(CustomerID),
    CONSTRAINT fk_act_membership FOREIGN KEY (MembershipID) REFERENCES membership(MembershipID)
);

USE membership_churn_db;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE customer_activity;

LOAD DATA LOCAL INFILE 'C:/Users/user/Desktop/Membership-Club-Churn-Analysis/01_data/processed/Customer_Activity.csv'
INTO TABLE customer_activity
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;

SET FOREIGN_KEY_CHECKS = 1;

SELECT COUNT(*) AS total_activity FROM customer_activity;



USE membership_churn_db;

DROP TABLE IF EXISTS customer_activity;

CREATE TABLE customer_activity (
    ActivityID VARCHAR(20) PRIMARY KEY,
    CustomerID VARCHAR(20) NOT NULL,
    MembershipID VARCHAR(20) NOT NULL,
    ActivityType VARCHAR(40),
    ActivityDate DATE,
    VenueName VARCHAR(100),
    DetailLabel VARCHAR(60),
    DetailQty INT,
    AmountSpent_INR DECIMAL(10,2),
    BookingChannel VARCHAR(40),
    SatisfactionRating_1to5 DECIMAL(3,1),
    CONSTRAINT fk_act_customer FOREIGN KEY (CustomerID) REFERENCES customer(CustomerID),
    CONSTRAINT fk_act_membership FOREIGN KEY (MembershipID) REFERENCES membership(MembershipID)
);
SHOW VARIABLES LIKE 'max_allowed_packet';
USE membership_churn_db;

SELECT 'customer' AS tbl, COUNT(*) AS rows_cnt FROM customer
UNION ALL
SELECT 'membership', COUNT(*) FROM membership
UNION ALL
SELECT 'customer_activity', COUNT(*) FROM customer_activity;

USE membership_churn_db;

SELECT
    COALESCE(Status, 'Unknown') AS status_val,
    COUNT(*) AS mem_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM membership), 2) AS pct
FROM membership
GROUP BY COALESCE(Status, 'Unknown')
ORDER BY mem_count DESC;

DESCRIBE membership_churn_db.membership;


USE membership_churn_db;

SELECT
    COALESCE(MembershipStatus, 'Unknown') AS membership_status,
    COALESCE(RenewalStatus, 'Unknown') AS renewal_status,
    COUNT(*) AS mem_count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM membership), 2) AS pct
FROM membership
GROUP BY 1, 2
ORDER BY mem_count DESC;


USE membership_churn_db;

CREATE OR REPLACE VIEW vw_membership_churn AS
SELECT
    m.*,
    c.City,
    CASE
        WHEN m.RenewalStatus IN ('Not Renewed', 'Cancelled') THEN 1
        WHEN m.MembershipStatus = 'Active' OR m.RenewalStatus = 'Renewed' THEN 0
        ELSE NULL
    END AS IsChurned,
    CASE
        WHEN m.RenewalStatus IN ('Not Renewed', 'Cancelled') THEN 'Churned'
        WHEN m.RenewalStatus = 'Pending Decision' THEN 'At Risk'
        WHEN m.MembershipStatus = 'Active' THEN 'Active'
        ELSE 'Renewed'
    END AS ChurnSegment
FROM membership m
LEFT JOIN customer c
    ON m.CustomerID = c.CustomerID;
