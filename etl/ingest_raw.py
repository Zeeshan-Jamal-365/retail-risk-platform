from pathlib import Path
import os

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

# 1. Locate the project directory
PROJECT_ROOT = Path(__file__).resolve().parent.parent

# 2. Load database credentials
load_dotenv(PROJECT_ROOT / ".env")

# 3. Locate the original dataset
CSV_PATH = PROJECT_ROOT / "data" / "raw" / "online_retail.csv"

# 4. Connect to PostgreSQL
db_url = URL.create(
    "postgresql+psycopg2",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT", "5432")),
    database=os.getenv("DB_NAME"),
)

engine = create_engine(db_url)

# 5. Read the original CSV
df = pd.read_csv(
    CSV_PATH,
    dtype=str,
    encoding="utf-8-sig",
    keep_default_na=False
)

print("CSV loaded successfully.")
print("Rows:", len(df))
print("Columns:", df.columns.tolist())

# 6. Map CSV columns to PostgreSQL columns
column_mapping = {
    "InvoiceNo": "invoice_no",
    "StockCode": "stock_code",
    "Description": "description",
    "Quantity": "quantity",
    "InvoiceDate": "invoice_date",
    "UnitPrice": "unit_price",
    "CustomerID": "customer_id",
    "Country": "country"
}

missing = set(column_mapping) - set(df.columns)

if missing:
    raise ValueError(f"Missing expected CSV columns: {missing}")

df = df.rename(columns=column_mapping)
df = df[list(column_mapping.values())]

# 7. Create the raw schema and table
with engine.begin() as conn:
    conn.execute(text("""
        CREATE SCHEMA IF NOT EXISTS raw;

        CREATE TABLE IF NOT EXISTS raw.online_retail (
            row_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
            invoice_no TEXT,
            stock_code TEXT,
            description TEXT,
            quantity TEXT,
            invoice_date TEXT,
            unit_price TEXT,
            customer_id TEXT,
            country TEXT
        );
    """))

# 8. Load the data in batches
# TRUNCATE makes repeated runs replace the previous import.
with engine.begin() as conn:
    conn.execute(text("TRUNCATE TABLE raw.online_retail RESTART IDENTITY"))

    df.to_sql(
        name="online_retail",
        con=conn,
        schema="raw",
        if_exists="append",
        index=False,
        chunksize=5000,
        method="multi"
    )

print("Data imported into PostgreSQL successfully!")

# 9. Verify the imported row count
with engine.connect() as conn:
    row_count = conn.execute(
        text("SELECT COUNT(*) FROM raw.online_retail")
    ).scalar_one()

print("PostgreSQL rows:", row_count)

assert row_count == len(df), "Row count mismatch!"
print("Verification passed.")