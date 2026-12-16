
-- ============================================================
-- 07 - business analysis queries
-- purpose: analyse sales, customers, products, and retail risk.
-- ============================================================


-- ============================================================
-- 1. overall sales performance
-- purpose: calculate key sales performance indicators.
-- ============================================================

select
    count(distinct invoice_no) as total_orders,
    sum(quantity) as total_units_sold,
    round(sum(line_amount), 2) as total_revenue,
    round(sum(line_amount) / nullif(count(distinct invoice_no), 0),2) as average_order_value,
    count(distinct customer_key) as unique_customers
from analytics.vw_valid_sales;
-- ============================================================
-- 2. monthly sales trends
-- purpose: identify revenue and order trends over time.
-- ============================================================

select
    year_number,
    month_number,
    month_name,
    total_orders,
    units_sold,
    round(revenue, 2) as revenue
from analytics.vw_monthly_sales
order by
    year_number,
    month_number;

-- ============================================================
-- 3. monthly revenue growth
-- purpose: measure month-over-month revenue changes.
-- ============================================================

with monthly_growth as (
    select
        year_number,
        month_number,
        revenue,
        lag(revenue) over (
            order by year_number, month_number
        ) as previous_month_revenue
    from analytics.vw_monthly_sales
)
select
    year_number,
    month_number,
    round(revenue, 2) as revenue,
    round(previous_month_revenue, 2) as previous_month_revenue,
    round(
        (revenue - previous_month_revenue) * 100.0
        / nullif(previous_month_revenue, 0),
        2
    ) as revenue_growth_pct
from monthly_growth
order by
    year_number,
    month_number;


-- ============================================================
-- 4. top 10 products by revenue
-- purpose: identify the highest-revenue products.
-- ============================================================

select
    stock_code,
    product_description,
    units_sold,
    round(revenue, 2) as revenue
from analytics.vw_product_sales
order by revenue desc
limit 10;


-- ============================================================
-- 5. top 10 countries by revenue
-- purpose: identify the strongest geographic markets.
-- ============================================================

select
    country,
    total_orders,
    units_sold,
    round(revenue, 2) as revenue
from analytics.vw_country_sales
order by revenue desc
limit 10;


-- ============================================================
-- 6. top 10 customers by revenue
-- purpose: identify high-value customers.
-- ============================================================

select
    customer_id,
    primary_country,
    total_orders,
    units_purchased,
    round(revenue, 2) as revenue
from analytics.vw_customer_sales
order by revenue desc
limit 10;

-- ============================================================
-- 7. customer revenue concentration
-- purpose: measure revenue contribution from top customers.
-- ============================================================

with ranked_customers as (
    select
        customer_id,
        revenue,
        row_number() over (
            order by revenue desc, customer_id
        ) as customer_rank
    from analytics.vw_customer_sales
)
select
    round(
        sum(revenue) filter (where customer_rank <= 10)
        * 100.0 / nullif(sum(revenue), 0),
        2
    ) as top_10_customer_revenue_pct
from ranked_customers;
-- ============================================================
-- 8. cancellation activity
-- purpose: measure cancellation frequency and value.
-- ============================================================

select
    count(*) as cancelled_rows,
    count(distinct invoice_no) as cancelled_invoices,
    sum(quantity) as cancelled_units,
    round(sum(line_amount), 2) as cancellation_line_amount,
    round(
        count(*) * 100.0
        / nullif((select count(*) from analytics.fact_sales), 0),
        2
    ) as cancellation_row_pct
from analytics.vw_cancellations;



-- ============================================================
-- 9. monthly cancellation trends
-- purpose: identify periods with high cancellation activity.
-- ============================================================

select
    d.year_number,
    d.month_number,
    d.month_name,
    count(*) as cancelled_rows,
    count(distinct c.invoice_no) as cancelled_invoices,
    round(sum(c.line_amount), 2) as cancellation_line_amount
from analytics.vw_cancellations as c
join analytics.dim_date as d
    on c.date_key = d.date_key
group by
    d.year_number,
    d.month_number,
    d.month_name
order by
    d.year_number,
    d.month_number;

-- ============================================================
-- 10. inventory adjustment indicators
-- purpose: identify negative quantities outside cancellations.
-- ============================================================

select
    count(*) as adjustment_rows,
    sum(quantity) as adjustment_units,
    round(sum(line_amount), 2) as adjustment_line_amount
from analytics.fact_sales
where is_negative_quantity = true
  and is_cancelled = false;

 
-- ============================================================
-- 11. nonpositive price indicators
-- purpose: monitor unusual pricing records.
-- ============================================================

select
    count(*) as nonpositive_price_rows,
    count(*) filter (
        where unit_price = 0
    ) as zero_price_rows,
    count(*) filter (
        where unit_price < 0
    ) as negative_price_rows
from analytics.fact_sales
where has_nonpositive_price = true;
 

-- ============================================================
-- 12. anonymous customer activity
-- purpose: measure transactions without customer identifiers.
-- ============================================================

select
    count(*) as anonymous_rows,
    round(
        count(*) * 100.0 / nullif((select count(*) from analytics.fact_sales), 0),
        2
    ) as anonymous_row_pct
from analytics.fact_sales
where is_anonymous_customer = true;

-- ============================================================
-- 13. weekday versus weekend sales
-- purpose: compare sales performance by day type.
-- ============================================================

select
    case
        when d.is_weekend then 'weekend'
        else 'weekday'
    end as day_type,
    count(distinct v.invoice_no) as total_orders,
    sum(v.quantity) as units_sold,
    round(sum(v.line_amount), 2) as revenue
from analytics.vw_valid_sales as v
join analytics.dim_date as d
    on v.date_key = d.date_key
group by
    d.is_weekend
order by
    d.is_weekend;



-- ============================================================
-- 14. data quality summary
-- purpose: monitor source-data quality indicators.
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

-- validate monthly revenue against overall sales

select
    (select sum(line_amount)
     from analytics.vw_valid_sales) as overall_revenue,

    (select sum(revenue)
     from analytics.vw_monthly_sales) as monthly_revenue;

