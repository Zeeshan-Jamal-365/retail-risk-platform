/* ============================================================
   04 - CREATE DIMENSIONS
   Purpose: Build dimension tables for the analytics star schema.
   ============================================================ */

-- ============================================================
-- 1. CUSTOMER DIMENSION
-- Purpose: Create one record for each identified customer.
-- ============================================================
drop table if exists analytics.dim_customer;

create table analytics.dim_customer (

    customer_key bigint generated always as identity primary key,
    customer_id text not null unique,
    primary_country text

);
with country_frequency as (
    select
    customer_id,
    country,
    count(*) as transaction_count,
    row_number() over(
        partition by customer_id
        order by count(*) desc, country
    ) as country_rank
    from staging.retail_transaction
    where customer_id is not null
    group by 
    customer_id, country
)

insert into analytics.dim_customer (
    customer_id,
    primary_country
)

select
customer_id,
country
from country_frequency
where country_rank = 1;

-- verify
select count(*) as customer_count
from analytics.dim_customer;

-- ============================================================
-- 2. CUSTOMER COUNTRY VALIDATION
-- Purpose: Check whether customers appear in multiple countries.
-- ============================================================


select customer_id,
count(distinct country) as country_count
from staging.retail_transaction
where customer_id is not null
group by customer_id
having count(distinct country)>1
order by country_count desc


-- ============================================================
-- 3. MULTI-COUNTRY CUSTOMER DETAILS
-- Purpose: Inspect country assignments for customers appearing
-- in more than one country.
-- ============================================================


select customer_id, country, count(*) as transaction_rows
from staging.retail_transaction
where customer_id in (
	select customer_id
	from staging.retail_transaction
	where customer_id is not null
	group by customer_id
	having count(distinct country) > 1
)
group by
customer_id, country
order by 
customer_id, transaction_rows desc

-- ============================================================
-- 4. product dimension
-- purpose: create one record for each unique product.
-- ============================================================

drop table if exists analytics.dim_product;

create table analytics.dim_product (
    product_key bigint generated always as identity primary key,
    stock_code text not null unique,
    product_description text
);


-- choose the most frequently occurring description per product.

with description_frequency as (
    select
        stock_code,
        description,
        count(*) as occurrence_count,
        row_number() over (
            partition by stock_code
            order by count(*) desc, description
        ) as description_rank
    from staging.retail_transaction
    where stock_code is not null
      and description is not null
    group by
        stock_code,
        description
),

preferred_description as (
    select
        stock_code,
        description
    from description_frequency
    where description_rank = 1
)

insert into analytics.dim_product (
    stock_code,
    product_description
)
select distinct
    s.stock_code,
    p.description
from staging.retail_transaction as s
left join preferred_description as p
    on s.stock_code = p.stock_code
where s.stock_code is not null;


-- verify the number of products inserted.

select
    count(*) as product_count
from analytics.dim_product;

-- ============================================================
-- 5. date dimension
-- purpose: create one record for each calendar date.
-- ============================================================
drop table if exists analytics.dim_date;

create table analytics.dim_date(
	date_key integer primary key,
    full_date date not null unique,
    day_of_month integer not null,
    day_name text not null,
    month_number integer not null,
    month_name text not null,
    quarter_number integer not null,
    year_number integer not null,
    is_weekend boolean not null
);


-- populate the date dimension using the transaction date range.

insert into analytics.dim_date (
    date_key,
    full_date,
    day_of_month,
    day_name,
    month_number,
    month_name,
    quarter_number,
    year_number,
    is_weekend
)
select
    to_char(calendar_date, 'yyyymmdd')::integer as date_key,
    calendar_date::date as full_date,
    extract(day from calendar_date)::integer as day_of_month,
    trim(to_char(calendar_date, 'day')) as day_name,
    extract(month from calendar_date)::integer as month_number,
    trim(to_char(calendar_date, 'month')) as month_name,
    extract(quarter from calendar_date)::integer as quarter_number,
    extract(year from calendar_date)::integer as year_number,
    extract(isodow from calendar_date) in (6, 7) as is_weekend
from generate_series(
    (select min(invoice_date)::date from staging.retail_transaction),
    (select max(invoice_date)::date from staging.retail_transaction),
    interval '1 day'
) as calendar_date;

-- verify the date dimension.
select
	count(*) as date_count,
	min(full_date) as first_date,
	max(full_date) as last_date
from analytics.dim_date;




