-- ============================================================
-- 05 - create fact sales
-- purpose: build the transaction-level sales fact table.
-- ============================================================

-- ============================================================
-- 1. create fact table
-- purpose: store measures, dimension keys, and quality flags.
-- ============================================================

drop table if exists analytics.fact_sales;

create table analytics.fact_sales (
	sales_key bigint generated always as identity primary key,
    source_row_id bigint not null unique,

    invoice_no text,
    customer_key bigint,
    product_key bigint not null,
    date_key integer not null,

    quantity integer not null,
    unit_price numeric(12, 2) not null,
    line_amount numeric(14, 2),

    country text,

    is_cancelled boolean not null,
    is_negative_quantity boolean not null,
    has_nonpositive_price boolean not null,
    is_anonymous_customer boolean not null,
    is_missing_description boolean not null,

    foreign key (customer_key)
        references analytics.dim_customer(customer_key),

    foreign key (product_key)
        references analytics.dim_product(product_key),

    foreign key (date_key)
        references analytics.dim_date(date_key)
);

-- ============================================================
-- 2. load fact table
-- purpose: connect staging transactions to dimension keys.
-- ============================================================

insert into analytics.fact_sales(
    source_row_id,
    invoice_no,
    customer_key,
    product_key,
    date_key,
    quantity,
    unit_price,
    line_amount,
    country,
    is_cancelled,
    is_negative_quantity,
    has_nonpositive_price,
    is_anonymous_customer,
    is_missing_description
)
select
    s.row_id,
    s.invoice_no,
    c.customer_key,
    p.product_key,
    d.date_key,
    s.quantity,
    s.unit_price,
    s.quantity * s.unit_price as line_amount,
    s.country,
    s.is_cancelled,
    s.is_negative_quantity,
    s.has_nonpositive_price,
    s.is_anonymous_customer,
    s.is_missing_description
from staging.retail_transaction as s
left join analytics.dim_customer as c
    on s.customer_id = c.customer_id
join analytics.dim_product as p
    on s.stock_code = p.stock_code
join analytics.dim_date as d
    on s.invoice_date::date = d.full_date;

-- ============================================================
-- 3. validate row count
-- purpose: confirm no staging transactions were lost.
-- ============================================================

select
	(select count(*) from staging.retail_transaction) as staging_rows,
	(select count(*) from analytics.fact_sales) as fact_rows;


-- ============================================================
-- 4. validate dimension keys
-- purpose: check for missing dimension references.
-- ============================================================

select
    count(*) filter (
        where customer_key is null
    ) as missing_customer_keys,

    count(*) filter (
        where product_key is null
    ) as missing_product_keys,

    count(*) filter (
        where date_key is null
    ) as missing_date_keys
from analytics.fact_sales;

-- ============================================================
-- 5. validate anonymous customers
-- purpose: confirm anonymous rows have no customer key.
-- ============================================================

select
    count(*) as anonymous_rows,
    count(*) filter (
        where customer_key is null
    ) as anonymous_without_customer_key
from analytics.fact_sales
where is_anonymous_customer = true;

-- ============================================================
-- 6. validate line amount
-- purpose: inspect calculated transaction values.
-- ============================================================

select
    min(line_amount) as minimum_line_amount,
    max(line_amount) as maximum_line_amount,
    sum(line_amount) as total_line_amount
from analytics.fact_sales;


-- ============================================================
-- 7. validate transaction flags
-- purpose: confirm staging flags were preserved.
-- ============================================================

select
	count(*) as total_rows,
	count(*) filter (
		where is_cancelled
	) as cancelled_rows,
	count(*) filter (
		where is_negative_quantity
	) as negative_quantity_rows,
	count(*) filter (
		where has_nonpositive_price
	) as nonpositive_price_rows,
	count(*) filter (
		where is_anonymous_customer
	) as anonymous_customer_rows,
    count(*) filter (
        where is_missing_description
    ) as missing_description_rows
from analytics.fact_sales;