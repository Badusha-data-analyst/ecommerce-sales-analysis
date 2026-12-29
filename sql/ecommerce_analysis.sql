-- E-commerce Sales Analysis (UCI Online Retail, GBP, 1 Dec 2010 to 9 Dec 2011)
--
-- Metric definitions
--   Valid Sale           : not a cancellation, Quantity > 0, UnitPrice > 0, not an 'A' (accounting) invoice
--   Return/Cancellation  : InvoiceNo starts with 'C' or Quantity < 0
--   Adjustment           : everything else (zero-price lines, bad-debt entries). Excluded from revenue.
--   Line revenue         : Quantity * UnitPrice
--   Net revenue          : Valid Sale revenue + Return/Cancellation revenue
--   AOV                  : Valid Sale revenue / distinct valid invoices
--   Product rankings     : exclude postage, fees and manual entries (IsProduct = 0)
--   Exact duplicate rows : kept, because the source has no line ID to prove they are errors

CREATE DATABASE IF NOT EXISTS ecommerce_db;
USE ecommerce_db;

-- STEP 1: Raw table (never edited after load)
DROP TABLE IF EXISTS raw_online_retail;
CREATE TABLE raw_online_retail (
    InvoiceNo   VARCHAR(20),
    StockCode   VARCHAR(30),
    Description VARCHAR(255),
    Quantity    INT,
    InvoiceDate VARCHAR(50),
    UnitPrice   DECIMAL(10, 2),
    CustomerID  VARCHAR(20),
    Country     VARCHAR(100)
);

-- STEP 2: Load the CSV (change the path to match your MySQL Uploads folder)
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/online_retail.csv'
INTO TABLE raw_online_retail
CHARACTER SET latin1
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(InvoiceNo, StockCode, Description, Quantity, InvoiceDate, UnitPrice, CustomerID, Country);

-- STEP 3: Cleaned table
DROP TABLE IF EXISTS cleaned_online_retail;
CREATE TABLE cleaned_online_retail AS
SELECT
    TRIM(InvoiceNo)   AS InvoiceNo,
    TRIM(StockCode)   AS StockCode,
    TRIM(Description) AS Description,
    Quantity,
    STR_TO_DATE(TRIM(InvoiceDate), '%c/%e/%Y %H:%i') AS InvoiceDateTime,
    DATE_FORMAT(STR_TO_DATE(TRIM(InvoiceDate), '%c/%e/%Y %H:%i'), '%Y-%m') AS SalesMonth,
    UnitPrice,
    NULLIF(TRIM(CustomerID), '') AS CustomerID,
    TRIM(Country) AS Country,
    ROUND(Quantity * UnitPrice, 2) AS LineRevenue,
    CASE
        WHEN TRIM(InvoiceNo) LIKE 'C%' OR Quantity < 0 THEN 'Return/Cancellation'
        WHEN TRIM(InvoiceNo) LIKE 'A%' OR UnitPrice <= 0 THEN 'Adjustment'
        ELSE 'Valid Sale'
    END AS TransactionType,
    CASE
        WHEN UPPER(TRIM(StockCode)) IN ('POST','DOT','M','D','S','B','C2','CRUK','PADS','AMAZONFEE','BANK CHARGES') THEN 0
        ELSE 1
    END AS IsProduct
FROM raw_online_retail;

-- Row check (expected total: 541,909)
SELECT TransactionType, COUNT(*) AS row_count, ROUND(SUM(LineRevenue), 2) AS total_gbp
FROM cleaned_online_retail
GROUP BY TransactionType;

-- Q1: Net revenue
SELECT
    ROUND(SUM(CASE WHEN TransactionType = 'Valid Sale' THEN LineRevenue ELSE 0 END), 2) AS valid_sales_gbp,
    ROUND(SUM(CASE WHEN TransactionType = 'Return/Cancellation' THEN LineRevenue ELSE 0 END), 2) AS returns_gbp,
    ROUND(SUM(CASE WHEN TransactionType <> 'Adjustment' THEN LineRevenue ELSE 0 END), 2) AS net_revenue_gbp
FROM cleaned_online_retail;

-- Q2, Q3: Valid orders, units sold, customers, average order value
SELECT
    COUNT(DISTINCT InvoiceNo) AS valid_orders,
    SUM(Quantity) AS units_sold,
    COUNT(DISTINCT CustomerID) AS identified_customers,
    ROUND(SUM(LineRevenue) / COUNT(DISTINCT InvoiceNo), 2) AS avg_order_value_gbp
FROM cleaned_online_retail
WHERE TransactionType = 'Valid Sale';

-- Q4: Top 10 products by revenue
SELECT StockCode, MAX(Description) AS product_name, SUM(Quantity) AS units,
       ROUND(SUM(LineRevenue), 2) AS revenue,
       DENSE_RANK() OVER (ORDER BY SUM(LineRevenue) DESC) AS revenue_rank
FROM cleaned_online_retail
WHERE TransactionType = 'Valid Sale' AND IsProduct = 1
GROUP BY StockCode
ORDER BY revenue DESC
LIMIT 10;

-- Q4: Top 10 products by units
SELECT StockCode, MAX(Description) AS product_name, SUM(Quantity) AS units,
       ROUND(SUM(LineRevenue), 2) AS revenue
FROM cleaned_online_retail
WHERE TransactionType = 'Valid Sale' AND IsProduct = 1
GROUP BY StockCode
ORDER BY units DESC
LIMIT 10;

-- Q5: Top 10 countries by revenue
SELECT Country, COUNT(DISTINCT InvoiceNo) AS valid_orders, ROUND(SUM(LineRevenue), 2) AS revenue
FROM cleaned_online_retail
WHERE TransactionType = 'Valid Sale'
GROUP BY Country
ORDER BY revenue DESC
LIMIT 10;

-- Countries with more than 100 valid orders (HAVING)
SELECT Country, COUNT(DISTINCT InvoiceNo) AS valid_orders, ROUND(SUM(LineRevenue), 2) AS revenue
FROM cleaned_online_retail
WHERE TransactionType = 'Valid Sale'
GROUP BY Country
HAVING COUNT(DISTINCT InvoiceNo) > 100
ORDER BY revenue DESC;

-- Q6: Monthly revenue with running total (December 2011 has only 9 days)
WITH monthly AS (
    SELECT SalesMonth, COUNT(DISTINCT InvoiceNo) AS valid_orders, SUM(LineRevenue) AS revenue
    FROM cleaned_online_retail
    WHERE TransactionType = 'Valid Sale'
    GROUP BY SalesMonth
)
SELECT SalesMonth, valid_orders, ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY SalesMonth), 2) AS running_total
FROM monthly
ORDER BY SalesMonth;

-- Q7: Top 10 customers
SELECT CustomerID, MAX(Country) AS country, COUNT(DISTINCT InvoiceNo) AS orders_count,
       ROUND(SUM(LineRevenue), 2) AS total_spend
FROM cleaned_online_retail
WHERE TransactionType = 'Valid Sale' AND CustomerID IS NOT NULL
GROUP BY CustomerID
ORDER BY total_spend DESC
LIMIT 10;

-- Q8: Share of identified customers with more than one invoice
WITH c AS (
    SELECT CustomerID, COUNT(DISTINCT InvoiceNo) AS invoices
    FROM cleaned_online_retail
    WHERE TransactionType = 'Valid Sale' AND CustomerID IS NOT NULL
    GROUP BY CustomerID
)
SELECT COUNT(*) AS customers,
       SUM(CASE WHEN invoices > 1 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN invoices > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_pct
FROM c;

-- Q9: Strongest and weakest full months (partial December 2011 excluded)
WITH monthly AS (
    SELECT SalesMonth, SUM(LineRevenue) AS revenue
    FROM cleaned_online_retail
    WHERE TransactionType = 'Valid Sale' AND SalesMonth < '2011-12'
    GROUP BY SalesMonth
),
ranked AS (
    SELECT SalesMonth, revenue,
           RANK() OVER (ORDER BY revenue DESC) AS best,
           RANK() OVER (ORDER BY revenue ASC)  AS worst
    FROM monthly
)
SELECT SalesMonth, ROUND(revenue, 2) AS revenue,
       CASE WHEN best = 1 THEN 'Strongest' ELSE 'Weakest' END AS label
FROM ranked
WHERE best = 1 OR worst = 1;

-- Q10: Top 10% customers revenue share
WITH spend AS (
    SELECT CustomerID, SUM(LineRevenue) AS spend
    FROM cleaned_online_retail
    WHERE TransactionType = 'Valid Sale' AND CustomerID IS NOT NULL
    GROUP BY CustomerID
),
ranked AS (
    SELECT spend, PERCENT_RANK() OVER (ORDER BY spend DESC) AS pr FROM spend
)
SELECT ROUND(100.0 * SUM(CASE WHEN pr <= 0.10 THEN spend ELSE 0 END) / SUM(spend), 2) AS top_10pct_customer_share
FROM ranked;

-- Q10: Top 10% products revenue share
WITH sales AS (
    SELECT StockCode, SUM(LineRevenue) AS revenue
    FROM cleaned_online_retail
    WHERE TransactionType = 'Valid Sale' AND IsProduct = 1
    GROUP BY StockCode
),
ranked AS (
    SELECT revenue, PERCENT_RANK() OVER (ORDER BY revenue DESC) AS pr FROM sales
)
SELECT ROUND(100.0 * SUM(CASE WHEN pr <= 0.10 THEN revenue ELSE 0 END) / SUM(revenue), 2) AS top_10pct_product_share
FROM ranked;
