# Marketplace – Revenue Leakage & Gap Analysis (SQL)

## Business problem
An online marketplace sells well, but profit is lower than expected. Money leaks out after the sale through **discounts, product returns, delivery (logistics) cost and payment gateway fees**. Management wants to know: *how big is the leak, where does it come from, and what should we fix first?*

## Data
6 tables: products (1,800), orders (22,000), discounts (9,000), returns (4,000), logistics cost (13,000), payment fees (6).
The data was dirty on purpose: blank categories and brands, an "INVALID" payment method, negative costs, orders with 0 quantity or 0 price, and several rows per order in the child tables.

![ER diagram](images/ER_Diagram.png)

## What I did
1. **Designed the database**: created tables, primary keys and foreign keys, and drew the ER diagram.
2. **Cleaned with SQL** inside a transaction: blanks → `UNKNOWN`, negative costs → `ABS()`, removed orders with no real sale.
3. **Answered 15 business questions** using `GROUP BY`, `JOIN`, `CASE`, **CTEs**, and **window functions** (`RANK()`, `STDDEV`).

**Assumptions:** cancelled orders excluded; only `return_flag = 'Y'` counts as a return; revenue = quantity × selling price.

## Key numbers
| Revenue | Gross profit | Total leakage | Leakage as % of gross profit |
|---|---|---|---|
| 50,626,603 | 26,682,662 | 9,257,807 | **34.7%** |

| Leak | Amount | Share of leakage |
|---|---|---|
| Discounts | 4,409,321 | 47.6% |
| Returns (revenue lost) | 3,017,060 | 32.6% |
| Logistics | 948,357 | 10.2% |
| Payment fees | 883,069 | 9.5% |

## Key findings and recommendations
1. **Discounts are the biggest leak, and they don't grow the basket.** Discounted orders earn 47% less profit (835 vs 1,573 per order) with the same order size. → Cap discounts and stop flat high-value coupons.
2. **508 orders got a discount larger than the order value**, using 62% of all discount money. → Add a rule: discount can never exceed order value.
3. **COD costs about 3× more in fees than UPI** for the same sales. → Nudge customers to UPI with a small incentive.
4. **577 orders spent more than 20% of their value on delivery**; 7 orders cost more to deliver than they were worth. → Set a minimum order value for free delivery.
5. **64 products sell below cost price.** → Fix their price or cost, or stop selling them.

## Files
- `marketplace_revenue_leakage.sql` – all DDL, cleaning and 15 task queries with comments
