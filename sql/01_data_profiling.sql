/* ============================================================
   01 - RAW DATA PROFILING
   Purpose: Understand the raw dataset before transformation.
   ============================================================ */


-- ============================================================
-- 1. DATASET OVERVIEW
-- Purpose: Measure dataset size and unique business entities.
-- ============================================================

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT invoice_no) AS unique_invoices,
    COUNT(DISTINCT stock_code) AS unique_products,
    COUNT(DISTINCT NULLIF(customer_id, '')) AS unique_customers,
    COUNT(DISTINCT country) AS unique_countries
FROM raw.online_retail;


-- ============================================================
-- 2. MISSING VALUES
-- Purpose: Identify incomplete fields that may affect analysis.
-- ============================================================

SELECT
    COUNT(*) AS total_rows,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(invoice_no), '') IS NULL
    ) AS missing_invoice_no,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(stock_code), '') IS NULL
    ) AS missing_stock_code,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(description), '') IS NULL
    ) AS missing_description,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(quantity), '') IS NULL
    ) AS missing_quantity,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(invoice_date), '') IS NULL
    ) AS missing_invoice_date,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(unit_price), '') IS NULL
    ) AS missing_unit_price,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(customer_id), '') IS NULL
    ) AS missing_customer_id,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(country), '') IS NULL
    ) AS missing_country

FROM raw.online_retail;


-- ============================================================
-- 3.1 DUPLICATE COUNT
-- Purpose: Count potentially repeated transaction records.
-- ============================================================

SELECT
    COUNT(*) -
    COUNT(
        DISTINCT (
            invoice_no,
            stock_code,
            description,
            quantity,
            invoice_date,
            unit_price,
            customer_id,
            country
        )
    ) AS potential_duplicate_rows
FROM raw.online_retail;


-- ============================================================
-- 3.2 DUPLICATE EXAMPLES
-- Purpose: Inspect repeated records before deciding what to do.
-- ============================================================

SELECT
    invoice_no,
    stock_code,
    description,
    quantity,
    invoice_date,
    unit_price,
    customer_id,
    country,
    COUNT(*) AS occurrence_count
FROM raw.online_retail
GROUP BY
    invoice_no,
    stock_code,
    description,
    quantity,
    invoice_date,
    unit_price,
    customer_id,
    country
HAVING COUNT(*) > 1
ORDER BY occurrence_count DESC
LIMIT 20;


-- ============================================================
-- 4.1 CANCELLATIONS & QUANTITY
-- Purpose: Identify returns, cancellations and unusual quantities.
-- ============================================================

SELECT
    COUNT(*) FILTER (
        WHERE invoice_no LIKE 'C%'
    ) AS cancellation_rows,

    COUNT(*) FILTER (
        WHERE quantity::INTEGER < 0
    ) AS negative_quantity_rows,

    COUNT(*) FILTER (
        WHERE quantity::INTEGER = 0
    ) AS zero_quantity_rows,

    MIN(quantity::INTEGER) AS min_quantity,
    MAX(quantity::INTEGER) AS max_quantity

FROM raw.online_retail
WHERE quantity ~ '^-?[0-9]+$';


-- ============================================================
-- 4.2 INSPECT RETURNS/CANCELLATIONS
-- Purpose: Understand negative quantities and cancellations.
-- ============================================================

SELECT
    invoice_no,
    stock_code,
    description,
    quantity,
    unit_price
FROM raw.online_retail
WHERE invoice_no LIKE 'C%'
   OR (
        quantity ~ '^-?[0-9]+$'
        AND quantity::INTEGER < 0
   )
LIMIT 30;


-- ============================================================
-- 5. UNIT PRICE
-- Purpose: Identify zero, negative and unusual prices.
-- ============================================================

SELECT
    COUNT(*) FILTER (
        WHERE unit_price::NUMERIC < 0
    ) AS negative_prices,

    COUNT(*) FILTER (
        WHERE unit_price::NUMERIC = 0
    ) AS zero_prices,

    MIN(unit_price::NUMERIC) AS min_price,
    MAX(unit_price::NUMERIC) AS max_price,
    ROUND(AVG(unit_price::NUMERIC), 2) AS avg_price

FROM raw.online_retail
WHERE unit_price ~ '^-?[0-9]+(\.[0-9]+)?$';


-- ============================================================
-- 6. DATE VALIDATION
-- Purpose: Confirm the transaction period and date coverage.
-- ============================================================

SELECT
    MIN(invoice_date::TIMESTAMP) AS first_transaction,
    MAX(invoice_date::TIMESTAMP) AS last_transaction,
    COUNT(DISTINCT invoice_date::DATE) AS active_dates
FROM raw.online_retail
WHERE NULLIF(TRIM(invoice_date), '') IS NOT NULL;