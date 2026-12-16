/* ============================================================
   03 - DATA QUALITY ANALYSIS
   Purpose: Investigate data-quality and business-rule issues
   before building the analytics model.
   ============================================================ */


-- ============================================================
-- 1. CANCELLATION VS NEGATIVE QUANTITY
-- Purpose: Understand the relationship between cancellations
-- and negative transaction quantities.
-- ============================================================



SELECT is_cancelled, is_negative_quantity,
COUNT(*) AS row_count
FROM staging.retail_transaction
GROUP BY is_cancelled, is_negative_quantity
ORDER BY is_cancelled, is_negative_quantity

-- ============================================================
-- 2. NON-CANCELLATION NEGATIVE QUANTITIES
-- Purpose: Inspect negative quantities not marked as cancellations.
-- ============================================================


SELECT row_id,
	   invoice_no,
	   stock_code,
	   description,
	   quantity,
	   unit_price,
	   customer_id,
	   country
	   FROM staging.retail_transaction
	   WHERE is_negative_quantity = TRUE
	   AND is_cancelled=FALSE
	   ORDER BY quantity
	   LIMIT 30;

-- ============================================================
-- 3. NEGATIVE QUANTITY & PRICE ANALYSIS
-- Purpose: Examine pricing of non-cancellation negative records.
-- ============================================================

SELECT
	COUNT(*) AS total_negative_non_cancelled,
	COUNT(*) FILTER(WHERE unit_price = 0)
	AS zero_price_rows,
	COUNT(*) FILTER(WHERE unit_price > 0)
	AS positive_price_rows,
	COUNT(*) FILTER(WHERE unit_price < 0)
	AS negative_price_rows
FROM staging.retail_transaction
WHERE is_negative_quantity = TRUE
 AND is_cancelled=FALSE;

-- ============================================================
-- 4. NON-POSITIVE PRICE ANALYSIS
-- Purpose: Understand records with zero or negative prices.
-- ============================================================

SELECT is_cancelled, is_negative_quantity,
COUNT(*) AS row_count
FROM staging.retail_transaction
WHERE has_nonpositive_price = TRUE
GROUP BY is_cancelled, is_negative_quantity
ORDER BY is_cancelled, is_negative_quantity
	

-- ============================================================
-- 5. NON-POSITIVE PRICE WITH POSITIVE QUANTITY
-- Purpose: Inspect non-sale records with non-positive prices.
-- ============================================================
SELECT row_id, invoice_no, stock_code, description, quantity, unit_price, customer_id, country
FROM staging. retail_transaction
WHERE has_nonpositive_price = TRUE
AND is_negative_quantity = FALSE
AND is_cancelled = FALSE
ORDER BY unit_price, quantity DESC
LIMIT 30



-- ============================================================
-- 6. NON-POSITIVE PRICE RECORD PROFILE
-- Purpose: Profile non-cancelled positive-quantity records
-- with zero or negative prices.
-- ============================================================

SELECT
COUNT(*) AS total_rows,
COUNT(*) FILTER(WHERE unit_price = 0) 
AS zero_price_rows,
COUNT(*) FILTER(WHERE unit_price < 0) 
AS negative_price_rows,
COUNT(*) FILTER(WHERE customer_id IS NOT NULL) 
AS identified_customer_rows,
COUNT(*) FILTER (WHERE customer_id IS NULL)
AS anonymous_customer_rows

FROM staging.retail_transaction
WHERE has_nonpositive_price = TRUE
AND is_negative_quantity = FALSE
AND is_cancelled = FALSE;

-- ============================================================
-- 7. CUSTOMER-LINKED NON-POSITIVE PRICE RECORDS
-- Purpose: Inspect non-positive price records associated
-- with identified customers.
-- ============================================================

SELECT
	row_id,
	invoice_no,
	stock_code,
	description,
	quantity,
	unit_price,
	customer_id,
	country
FROM staging.retail_transaction
WHERE has_nonpositive_price = TRUE
AND is_negative_quantity = FALSE
AND is_cancelled = FALSE
AND customer_id IS NOT NULL
ORDER BY unit_price, invoice_date;


-- ============================================================
-- 8. ANONYMOUS CUSTOMER ANALYSIS
-- Purpose: Understand transactions without a Customer ID.
-- ============================================================

SELECT
    COUNT(*) AS anonymous_rows,

    COUNT(*) FILTER (
        WHERE is_cancelled = TRUE
    ) AS cancelled_rows,

    COUNT(*) FILTER (
        WHERE is_negative_quantity = TRUE
    ) AS negative_quantity_rows,

    COUNT(*) FILTER (
        WHERE has_nonpositive_price = TRUE
    ) AS nonpositive_price_rows,

    COUNT(*) FILTER (
        WHERE is_missing_description = TRUE
    ) AS missing_description_rows

FROM staging.retail_transaction
WHERE is_anonymous_customer = TRUE;
-- ============================================================
-- 9. MISSING DESCRIPTION ANALYSIS
-- Purpose: Profile records without product descriptions.
-- ============================================================
SELECT
	COUNT(*) AS missing_description_rows,

	COUNT(*) FILTER (
		WHERE is_anonymous_customer = TRUE
	) AS anonymous_customer_rows,

	COUNT(*) FILTER (
		WHERE is_negative_quantity = TRUE
	) AS negative_quantity_rows,
	
	COUNT(*) FILTER (
		WHERE has_nonpositive_price = TRUE
	) AS nonpositive_price_rows,

	COUNT(*) FILTER (
		WHERE is_cancelled = TRUE
	) AS cancelled_rows
FROM staging.retail_transaction
WHERE is_missing_description = TRUE;

-- ============================================================
-- 10. POTENTIAL DUPLICATE ANALYSIS
-- Purpose: Measure repeated transaction records before deciding
-- whether any deduplication rule is justified.
-- ============================================================
WITH duplicate_groups AS(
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
	FROM staging.retail_transaction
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
)
SELECT
	COUNT(*) AS duplicate_groups,
	SUM(occurrence_count) AS rows_in_duplicate_groups,
	SUM(occurrence_count - 1) AS potential_duplicate_rows,
	MAX(occurrence_count) AS largest_dupllicate_group
FROM duplicate_groups;





