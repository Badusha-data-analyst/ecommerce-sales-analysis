# Data preparation

## Steps

1. Unzip `data/Online Retail.zip` and open `Online Retail.xlsx` in Excel.
2. Format the `InvoiceDate` column as `m/d/yyyy h:mm`, then save as `online_retail.csv`.
3. Copy the CSV to the MySQL `Uploads` folder and update the path in `sql/ecommerce_analysis.sql`.
4. Run the script. The raw table is never edited; all cleaning happens in `cleaned_online_retail`.
5. Open the Power BI file and click **Refresh**.

## Rules

| Rule | Treatment |
|---|---|
| Invoice starts with `C`, or negative quantity | Return/Cancellation, analysed separately and subtracted in net revenue |
| Zero or negative price, or invoice starts with `A` | Adjustment, excluded from revenue |
| Missing `CustomerID` (135,080 rows) | Kept in revenue, left out of customer metrics only |
| Postage, fees, manual entries | Kept in revenue, left out of product rankings |
| Exact duplicate rows (5,268 extra copies) | Kept, because there is no line ID to prove they are errors |
| Currency and time | GBP; timestamps used as recorded, with no timezone conversion |

## Why customer counts are lower

About a quarter of the rows have no `CustomerID`, so customer metrics cover fewer transactions than revenue metrics.

## Validation

Power BI must show the same valid sales, returns, net revenue, valid orders and average order value as the SQL queries.
