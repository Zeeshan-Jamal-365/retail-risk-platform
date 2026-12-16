/* ============================================================
   02 - CREATE STAGING TABLE
   Purpose: Convert raw retail data into typed, analysis-ready
   data while preserving business and data-quality information.
   ============================================================ */
   
-- ============================================================
-- 1. RESET STAGING TABLE
-- Purpose: Allow the staging table to be rebuilt safely.
-- ============================================================

DROP TABLE IF EXISTS staging.retail_transaction;


-- ============================================================
-- 2. CREATE STAGING TABLE
-- Purpose: Convert raw data into analysis-ready data.
-- ============================================================
CREATE TABLE staging.retail_transaction AS
SELECT r.row_id,
NULLIF(TRIM(r.invoice_no), '') AS invoice_no,
NULLIF(TRIM(r.stock_code), '') AS stock_code,
NULLIF(TRIM(r.description), '') AS description,

NULLIF(TRIM(r.quantity), '')::INTEGER AS quantity,

NULLIF(TRIM(r.invoice_date), '')::TIMESTAMP AS invoice_date,

NULLIF(TRIM(r.unit_price), '')::NUMERIC(12, 2) AS unit_price,

NULLIF(TRIM(r.customer_id), '') AS customer_id,

NULLIF(TRIM(r.country), '') AS country,

-- ========================================================
-- 3. BUSINESS & DATA-QUALITY FLAGS
-- Purpose: Identify important records without deleting them.
-- ========================================================
r.invoice_no LIKE 'C%' AS is_cancelled,
r.quantity::INTEGER < 0 AS is_negative_quantity,
r.unit_price::NUMERIC <= 0 AS has_nonpositive_price,

NULLIF(TRIM(r.customer_id), '') IS NULL AS is_anonymous_customer,
NULLIF(TRIM(r.description), '') IS NULL AS is_missing_description
FROM raw.online_retail AS r;

-- ============================================================
-- 4. VERIFY STAGING TABLE
-- Purpose: Confirm row count and transformation results.
-- ============================================================


SELECT
COUNT (*) AS total_rows,
COUNT(*) FILTER (WHERE is_cancelled) AS cancelled_rows,
COUNT(*) FILTER (WHERE is_negative_quantity) AS negative_quantity_rows,
COUNT(*) FILTER (WHERE has_nonpositive_price) AS nonpositive_price_rows,
COUNT (*) FILTER (WHERE is_missing_description) AS missing_description_rows,
COUNT (*) FILTER (WHERE is_anonymous_customer) AS anonymous_customer_rows
FROM staging.retail_transaction;





