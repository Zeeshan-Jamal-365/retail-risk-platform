# Retail Risk & Business Intelligence Platform

An end-to-end analytics project that converts UK retail transaction data into validated sales, customer, product and data-quality insights.

Built with **Python, PostgreSQL, SQL and Power BI**, the project demonstrates an analytical workflow from raw CSV ingestion through a dimensional warehouse to an executive-ready BI model.

<p align="left">
  <img src="https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white" alt="Python"/>
  <img src="https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white" alt="PostgreSQL"/>
  <img src="https://img.shields.io/badge/Power%20BI-F2C811?logo=powerbi&logoColor=black" alt="Power BI"/>
  <img src="https://img.shields.io/badge/SQL-CC2927" alt="SQL"/>
</p>

## Project outcome

The result is a three-page Power BI report that gives decision-makers one consistent view of commercial performance and retail risk:

- **Executive Overview** - sales trends, order volume and top-selling merchandise
- **Customer Intelligence** - purchase frequency, customer value and revenue concentration
- **Retail Risk & Data Quality** - cancellations, pricing exceptions, inventory adjustments and missing customer IDs

The reporting model reconciles with PostgreSQL: Power BI headline measures match independently written SQL queries.

## Validated results

| KPI | Validated value |
| --- | ---: |
| Gross sales | **£10.67m** |
| Orders | **19,960** |
| Average order value | **£534.40** |
| Unique identified customers | **4,338** |

These figures cover the reporting period represented in the dataset, with valid sales only. December 2011 is marked as a partial month because the source contains transactions for 1-9 December only.

## What I built

### 1. Reliable ingestion

The Python ingestion process:

- reads the source CSV with explicit text typing
- maps source fields to PostgreSQL-ready column names
- creates the raw table when needed
- truncates and reloads the table for repeatable imports
- verifies that the database row count matches the source file

### 2. Analytical SQL model

The SQL layer transforms raw records into:

- a typed staging table with preserved data-quality flags
- customer, product and date dimensions
- a transaction-level fact table
- reusable views for sales, customers, products, countries and exceptions

The fact table retains cancellation, negative quantity, non-positive price and anonymous customer indicators so reporting can separate valid sales from operational risks.

### 3. Power BI reporting

Power BI combines the PostgreSQL reporting views into a consistent star-schema model with:

- headline KPI cards
- monthly and geographic sales analysis
- ranked product and customer views
- exception and data-quality reporting
- a clear partial-month indicator for December 2011

The PBIX file is available in [`power_bi/retail_risk_BI.pbix`](power_bi/retail_risk_BI.pbix).

## Architecture

```text
CSV source
    |
    v
Python ingestion (pandas + SQLAlchemy)
    |
    v
PostgreSQL raw schema
    |
    v
Staging transformations and data-quality flags
    |
    v
Analytics star schema
    |
    +-- dim_customer
    +-- dim_product
    +-- dim_date
    +-- fact_sales
    |
    v
Reporting views
    |
    v
Power BI dashboards
```

## Business rules

- **Line sales:** `quantity x unit price`
- **Order count:** each distinct invoice represents one order
- **Valid sales:** exclude cancelled lines, negative quantities and zero or negative prices
- **Exceptions:** retained in the fact model and reported separately rather than silently deleted
- **Missing customer IDs:** still contribute to sales and orders, but not to unique identified-customer totals
- **Product ranking:** postage and manual charge records are excluded only from the top-products view
- **December 2011:** flagged as partial because it contains 1-9 December only

## Data-quality coverage

The model explicitly tracks:

- cancelled transactions
- negative quantity adjustments
- zero and negative prices
- missing customer IDs
- missing product descriptions
- duplicate and unusual source records

Keeping these records makes the platform more useful for retail operations: it supports both commercial reporting and exception management.

## Repository guide

| Path | Purpose |
| --- | --- |
| [`etl/`](etl/) | PostgreSQL connection tests and repeatable CSV ingestion |
| [`sql/`](sql/) | Raw profiling, staging, dimensions, fact table and reporting views |
| [`notebooks/`](notebooks/) | EDA, KPI analysis and star-schema exploration |
| [`power_bi/`](power_bi/) | Power BI report |
| [`data/`](data/) | Source, warehouse and processed datasets |

## Reproduce the project

### Prerequisites

- Python 3.10 or later
- PostgreSQL
- Power BI Desktop
- Access to the source CSV

### 1. Install Python dependencies

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 2. Configure PostgreSQL

Create a `.env` file in the project root:

```env
DB_HOST=localhost
DB_PORT=5432
DB_USER=your_username
DB_PASSWORD=your_password
DB_NAME=retail_risk
```

Test the connection:

```bash
python etl/test_connection.py
```

### 3. Load the raw data

Place the source CSV at `data/raw/online_retail.csv`, then run:

```bash
python etl/ingest_raw.py
```

Create the `raw`, `staging` and `analytics` schemas if they do not already exist, then execute the SQL files in numbered order:

```text
sql/01_data_profiling.sql
sql/02_create_staging.sql
sql/03_data_quality.sql
sql/04_create_dimensions.sql
sql/05_create_fact_sales.sql
sql/06_create_views.sql
sql/07_business_queries.sql
```

The business-query file includes reconciliation checks for sales, orders, customer counts and monthly revenue.

### 4. Open the report

Open `power_bi/retail_risk_BI.pbix` in Power BI Desktop and update the PostgreSQL connection if required.

## Validation

Four headline Power BI measures were checked against [`sql/07_business_queries.sql`](sql/07_business_queries.sql):

- Gross sales: **£10.67m**
- Orders: **19,960**
- Average order value: **£534.40**
- Unique customers: **4,338**

The gross-sales and monthly-revenue calculations are reconciled in SQL so that aggregate reporting totals do not drift from the analytical fact data.

## Skills demonstrated

- ETL development with Python and SQLAlchemy
- PostgreSQL warehouse design
- Star-schema modelling
- Data profiling and quality assessment
- SQL aggregation and window functions
- Reusable reporting views
- KPI reconciliation
- Power BI dashboard design
- Translating retail data rules into consistent BI definitions

## Data source

Daqing Chen (2015), [Online Retail](https://doi.org/10.24432/C5BW33), UCI Machine Learning Repository. Licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
