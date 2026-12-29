# E-commerce Sales Analysis (SQL + Power BI)

An online retailer in the UK wants to know where its money comes from: which products sell, which customers matter, and how sales move through the year. I used MySQL to clean the data and answer those questions, then built a three-page Power BI dashboard on top of it.

**Tools:** MySQL, Power BI (DAX)
**Data:** [UCI Online Retail](https://archive.ics.uci.edu/dataset/352/online+retail), 541,909 rows from 1 December 2010 to 9 December 2011, in GBP

## The dashboard

### Overview
![Overview](images/overview.png)

### Product performance
![Product performance](images/product-performance.png)

### Customers and geography
![Customers and geography](images/customer-geography.png)

You can filter every page by date, country and product.

## The numbers

| Metric | Value |
|---|---|
| Valid sales | £10,655,622 |
| Returns and cancellations | -£896,812 |
| Net revenue | £9,758,810 |
| Valid orders | 19,959 |
| Average order value | £533.88 |
| Units sold | 5,588,371 |
| Identified customers | 4,338 |
| Repeat customers | 65.58% |

## What I found

- **The year builds towards Christmas.** November 2011 was the best month at £1.51M, nearly three times February's £524K. December 2011 only has nine days of data, so I left it out of that comparison.
- **This is mostly a UK business.** The United Kingdom brings in about 85% of valid sales.
- **A small group of customers carries a lot of weight.** The top 10% account for 61% of sales from identified customers.
- **Most customers come back.** About two in three placed more than one order.
- **Products are concentrated too.** The top 10% of products bring in 61% of product sales.
- **Big sellers need a second look.** *Paper Craft, Little Birdie* tops the units chart, but that huge order was cancelled. Product charts show gross sales, so it still appears there.

## How I handled the data

- The raw table is never edited. All cleaning happens in a separate table.
- Cancelled invoices and negative quantities are counted as returns and subtracted to get net revenue.
- Zero-price lines and bad-debt entries are not counted as sales.
- About a quarter of rows have no customer ID. They stay in revenue but are left out of customer figures.
- Postage, fees and manual entries stay in revenue but are not ranked as products.

The full rules are in [docs/data_preparation.md](docs/data_preparation.md), and the DAX is in [docs/measures.md](docs/measures.md).

## What's in this repository

```
sql/ecommerce_analysis.sql      cleaning and business questions
data/Online Retail.zip          original dataset from UCI (Excel file)
dashboard/                      Power BI file
theme/ocean-theme.json          report theme
docs/                           cleaning rules and DAX measures
images/                         dashboard screenshots
```

## Try it yourself

1. Unzip `data/Online Retail.zip` and save the Excel file as `online_retail.csv`, keeping dates like `12/1/2010 8:26`.
2. Put it in your MySQL `Uploads` folder and run `sql/ecommerce_analysis.sql`.
3. Open the file in `dashboard/` with Power BI Desktop and click **Refresh**.

## Data credit

Online Retail dataset by Daqing Chen, [UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/352/online+retail), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The file here is the original download from UCI.
