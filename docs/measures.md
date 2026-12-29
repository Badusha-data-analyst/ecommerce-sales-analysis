# DAX measures

The table `ecommerce_db cleaned_online_retail` is renamed to `sales` in Power BI.

```DAX
Valid Sales = CALCULATE(SUM(sales[LineRevenue]), sales[TransactionType] = "Valid Sale")

Returns Impact = CALCULATE(SUM(sales[LineRevenue]), sales[TransactionType] = "Return/Cancellation")

Net Revenue = [Valid Sales] + [Returns Impact]

Valid Orders = CALCULATE(DISTINCTCOUNT(sales[InvoiceNo]), sales[TransactionType] = "Valid Sale")

AOV = DIVIDE([Valid Sales], [Valid Orders], 0)

Units Sold = CALCULATE(SUM(sales[Quantity]), sales[TransactionType] = "Valid Sale")

Customers = CALCULATE(DISTINCTCOUNT(sales[CustomerID]), sales[TransactionType] = "Valid Sale", NOT ISBLANK(sales[CustomerID]))

Repeat Customer % =
VAR Buyers = FILTER(VALUES(sales[CustomerID]), NOT ISBLANK(sales[CustomerID]) && [Valid Orders] > 0)
RETURN DIVIDE(COUNTROWS(FILTER(Buyers, [Valid Orders] > 1)), COUNTROWS(Buyers))

Product Sales = CALCULATE([Valid Sales], sales[IsProduct] = 1)

Product Units = CALCULATE([Units Sold], sales[IsProduct] = 1)

Product Contribution % =
DIVIDE([Product Sales], CALCULATE([Product Sales], ALL(sales[Description], sales[StockCode])))
```


Customer chart measure:

```DAX
Customer Sales = IF(NOT ISBLANK(SELECTEDVALUE(sales[CustomerID])), [Valid Sales])
```
