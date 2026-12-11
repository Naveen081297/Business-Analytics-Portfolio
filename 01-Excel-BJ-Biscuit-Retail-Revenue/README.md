# B&J Biscuit – Retail Revenue Analysis (Excel)

## Business problem
B&J's leadership could not see what drives sales and profit. The 12,000 sales records of 2024 were messy: buyer name and city were stuck in one column with symbols and extra spaces, prices sat in a separate sheet, and numbers were stored as text. So nobody could answer: *which biscuits, customers, sales reps and cities make us money?*

## What I did
1. **Cleaned** the data: TRIM, CLEAN, SUBSTITUTE, LEFT / MID / FIND, PROPER; split buyer name and city; converted to an Excel Table.
2. **Linked** product cost and price with **XLOOKUP**.
3. **Calculated** Revenue, Cost, Profit, Profit Margin %, Age and Age Group (**IFS**).
4. **Built KPIs** with Pivot Tables for products, customers (gender, age group, top buyers), sales reps, cities and payment methods.
5. **Created 7 charts** and an **interactive dashboard** with 5 KPI cards, slicers and a timeline.

![Dashboard](images/dashboard.png)

## Key numbers
| Revenue | Profit | Margin | Packets sold |
|---|---|---|---|
| ₹6.16 crore | ₹2.68 crore | 43.5% | 30.5 lakh |

*(Currency is not given in the data; values are shown in ₹.)*

## Key findings and recommendations
1. **Revenue fell 73% from July to August** (₹66–79 lakh a month down to about ₹20 lakh) and never recovered. → Investigate the cause first: lost distributor, stock problem or competitor.
2. **Good Day is 3rd in packets sold but keeps only ₹1 per packet** (cost ₹10, price ₹11). Tiger and Britannia also keep under 19%. → Review price or cost of these brands.
3. **Top 3 biscuits (Unibic, Little Hearts, Oreo) bring 56% of revenue**; Unibic earns a 77.8% margin. → Keep them always in stock.
4. **"Robert Hernandez" looked like the top buyer, but the name belongs to 10 different people** in 10 cities. With a Buyer ID (name + city), the real top buyer is only 0.16% of sales. → Sales are spread across many small buyers, so losing one customer is low risk.
5. **Men bring 84% of revenue.** → Target offers at female buyers to grow.

## Files
- `BJ_Biscuit_Sales_Analysis.xlsx` – cleaned data, pivots, charts and dashboard
