-- ============================================================
-- 06 - create analytics views
-- purpose: prepare reusable datasets for reporting and bi.
-- ============================================================


-- ============================================================
-- 1. valid sales view
-- purpose: isolate normal positive-value sales transactions.
-- ============================================================

drop view if exists analytics.vw_valid_sales;


create view analytics.vw_valid_sales as
select
    f.sales_key,
    f.source_row_id,
    f.invoice_no,
    f.customer_key,
    f.product_key,
    f.date_key,
    f.quantity,
    f.unit_price,
    f.line_amount,
    f.country
from analytics.fact_sales as f
where f.is_cancelled = false
  and f.is_negative_quantity = false
  and f.has_nonpositive_price = false;



-- ============================================================
-- 2. sales detail view
-- purpose: combine valid sales with descriptive dimensions.
-- ============================================================

drop view if exists analytics.vw_sales_detail;

create view analytics.vw_sales_detail as
select
    v.sales_key,
    v.invoice_no,

    v.customer_key,
    c.customer_id,

    v.product_key,
    p.stock_code,
    p.product_description,

    v.date_key,
    d.full_date,
    d.day_name,
    d.month_number,
    d.month_name,
    d.quarter_number,
    d.year_number,
    d.is_weekend,

    v.quantity,
    v.unit_price,
    v.line_amount,
    v.country
from analytics.vw_valid_sales as v
left join analytics.dim_customer as c
    on v.customer_key = c.customer_key
join analytics.dim_product as p
    on v.product_key = p.product_key
join analytics.dim_date as d
    on v.date_key = d.date_key;


-- ============================================================
-- 3. monthly sales view
-- purpose: summarize sales performance by month.
-- ============================================================

drop view if exists analytics.vw_monthly_sales;

create view analytics.vw_monthly_sales as
select
	d.year_number,
	d.month_number,
	d.month_name,
	count(distinct v.invoice_no) as total_orders,
	sum(v.quantity) as units_sold,
	sum(v.line_amount) as revenue
from analytics.vw_valid_sales as v
join analytics.dim_date as d
	on v.date_key = d.date_key
group by
	d.year_number,
	d.month_number,
	d.month_name;

-- ============================================================
-- 4. product sales view
-- purpose: summarize sales performance by product.
-- ============================================================

drop view if exists analytics.vw_product_sales;

create view analytics.vw_product_sales as
select
    p.product_key,
    p.stock_code,
    p.product_description,
    sum(v.quantity) as units_sold,
    sum(v.line_amount) as revenue
from analytics.vw_valid_sales as v
join analytics.dim_product as p
    on v.product_key = p.product_key
group by
    p.product_key,
    p.stock_code,
    p.product_description;

-- ============================================================
-- 5. country sales view
-- purpose: summarize sales performance by country.
-- ============================================================

drop view if exists analytics.vw_country_sales;
	
create view analytics.vw_country_sales as
select
    v.country,
    count(distinct v.invoice_no) as total_orders,
    sum(v.quantity) as units_sold,
    sum(v.line_amount) as revenue
from analytics.vw_valid_sales as v
group by
    v.country;

-- ============================================================
-- 6. customer sales view
-- purpose: summarize sales for identified customers.
-- ============================================================

drop view if exists analytics.vw_customer_sales;

create view analytics.vw_customer_sales as
select
    c.customer_key,
    c.customer_id,
    c.primary_country,
    count(distinct v.invoice_no) as total_orders,
    sum(v.quantity) as units_purchased,
    sum(v.line_amount) as revenue
from analytics.vw_valid_sales as v
join analytics.dim_customer as c
    on v.customer_key = c.customer_key
group by
    c.customer_key,
    c.customer_id,
    c.primary_country;


-- ============================================================
-- 7. cancellation view
-- purpose: summarize cancelled transaction activity.
-- ============================================================

drop view if exists analytics.vw_cancellations;

create view analytics.vw_cancellations as
select
    f.sales_key,
    f.invoice_no,
    f.customer_key,
    f.product_key,
    f.date_key,
    f.quantity,
    f.unit_price,
    f.line_amount,
    f.country
from analytics.fact_sales as f
where f.is_cancelled = true;


-- ============================================================
-- 8. validate views
-- purpose: confirm the main reporting views contain data.
-- ============================================================



select
    (select count(*) from analytics.vw_valid_sales)
        as valid_sales_rows,

    (select count(*) from analytics.vw_sales_detail)
        as sales_detail_rows,

    (select count(*) from analytics.vw_monthly_sales)
        as monthly_rows,

    (select count(*) from analytics.vw_product_sales)
        as product_rows,

    (select count(*) from analytics.vw_country_sales)
        as country_rows,

    (select count(*) from analytics.vw_customer_sales)
        as customer_rows,

    (select count(*) from analytics.vw_cancellations)
        as cancellation_rows;






