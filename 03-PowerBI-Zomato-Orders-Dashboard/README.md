# Zomato – Orders & Restaurant Dashboard (MySQL + Power BI)

## Business problem
Zomato's managers must decide **where to add restaurants, delivery riders and offers**. Orders, revenue and ratings were split across two files, so nobody had the full picture. This project cleans and joins the data in MySQL and builds a Power BI dashboard that city managers can filter in one click.

## Data
2024 data: 15,000 orders and 500 restaurants across Mumbai, Bangalore, Delhi, Kolkata and Chennai.

## What I did
1. **MySQL:** loaded both tables, checked duplicates (`GROUP BY … HAVING`) and missing values (0 found), ran exploration queries, and **JOINed** the tables to export 15,000 rows.
2. **Power Query:** fixed date type, removed duplicate columns.
3. **Data model:** one-to-many relationship on `restaurant_id`.
4. **DAX measures:** Total Revenue, Total Orders, AOV, Revenue Prev Month (`CALCULATE` + `DATEADD`), MoM %.
5. **Dashboard:** KPI cards, trend, city, area treemap, top 5 restaurants, heat map, sales table with conditional formatting, rating charts, and slicers for city, area and price range.

![Dashboard](images/dashboard.png)

## Key numbers
| Revenue | Orders | Average order value (AOV) |
|---|---|---|
| 15.57M | 15,000 | 1,038 |

## Key findings and recommendations
1. **Volume drives revenue, not order value.** AOV is about 1,038 in every city and area; the top 5 restaurants get 41–50 orders vs an average of 30. → Focus on order count: visibility, offers and faster delivery.
2. **Mumbai and Bangalore bring 44.6% of orders** and 45% of restaurants. → Protect these cities with enough riders in peak months (Mumbai: 300 orders in November).
3. **Revenue is flat through the year** (1.26M–1.38M a month); April is the peak, May fell 8%. → Plan steady capacity; repeat April-style offers in May and June.
4. **Nothing in the data explains ratings**: delivery time vs rating correlation is −0.005, and price makes almost no difference (3.71–3.79). → Collect food quality and review text data.

## Files
- `zomato_queries.sql` – MySQL cleaning and exploration queries
- `Zomato_Orders_Joined.xlsx` – joined dataset exported from MySQL
- `Zomato_Dashboard.pdf` – all report pages
- `Zomato_Presentation.pptx` – 15-slide presentation
- `Zomato_Findings_Report.docx` – findings and recommendations
- `Zomato_Dashboard.pbix` – Power BI file
