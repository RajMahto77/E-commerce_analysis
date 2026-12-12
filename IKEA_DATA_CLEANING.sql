-- checking is data inserted correctly or not.

SELECT COUNT(*) AS Total_Rows
FROM [dbo].[Year 2009-2010];

SELECT COUNT(*) AS Total_Rows
FROM [dbo].[Year 2010-2011];

--COMBINE BOTH YEAR AND CONVERT TYPE SAFELY

SELECT
    Invoice,
    StockCode,
    Description,
    Quantity,

    COALESCE(
        TRY_CONVERT(DATETIME2, InvoiceDate, 120),
        TRY_CONVERT(DATETIME2, InvoiceDate, 105)
    ) AS InvoiceDate,

    TRY_CONVERT(DECIMAL(10,2), Price) AS Price,

    Customer_ID,
    Country,
    '2009-2010' AS SourceSheet

INTO dbo.RetailCombined
FROM dbo.[Year 2009-2010]

UNION ALL

SELECT
    Invoice,
    StockCode,
    Description,
    Quantity,

    COALESCE(
        TRY_CONVERT(DATETIME2, InvoiceDate, 120),
        TRY_CONVERT(DATETIME2, InvoiceDate, 105)
    ) AS InvoiceDate,

    TRY_CONVERT(DECIMAL(10,2), Price) AS Price,

    Customer_ID,
    Country,
    '2010-2011' AS SourceSheet

FROM dbo.[Year 2010-2011];


-- CONFIRM THE DATA CONVERSION WORK CLEARLY

SELECT COUNT(*) AS total_row FROM dbo.RetailCombined;
SELECT COUNT(*) AS failed_date FROM dbo.[Year 2009-2010] WHERE InvoiceDate IS NULL;
SELECT COUNT(*) AS failed_price FROM dbo.[Year 2010-2011] WHERE Price IS NULL;

-- CLEANING THE DATA 
-- STEP 1. MISSING CUSTOMER ID

SELECT COUNT(*) AS Missing_customer_id 
FROM dbo.RetailCombined WHERE Customer_ID is NULL;

--STEP 2. NEGATIVE OR ZERO QUANTITY
SELECT COUNT(*) AS Negative_qty
FROM dbo.RetailCombined WHERE Quantity <= 0;

--STEP 3. EXACT DUPLICATE ROWS
SELECT Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer_ID, Country,
    COUNT(*) AS exact_duplicate
FROM dbo.RetailCombined     
GROUP BY Invoice, StockCode, Description, Quantity, InvoiceDate, Price, Customer_ID, Country
HAVING COUNT(*) > 1;

-- STEP 4. DEDUPLICATE AND PRODUCE THE FINAL CLEANED TABLE

-- Step A: IDENTIFY DUPLICATE RECORDS
WITH deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                Invoice,StockCode,Description,Quantity,InvoiceDate,Price,Customer_ID,Country
            ORDER BY SourceSheet
        ) AS RowNum
    FROM dbo.RetailCombined
)

-- Step B: CREATE A CLEANED TABLE
SELECT
    Invoice,StockCode,Description,Quantity,InvoiceDate,Price,Customer_ID,Country,SourceSheet
INTO dbo.RetailCleaned
FROM deduped
WHERE RowNum = 1;


select count(*) from dbo.RetailCleaned;
