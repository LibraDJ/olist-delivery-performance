# Olist Delivery Performance: Where and Why Orders Arrive Late

**Business question:** Where are deliveries running late, what does lateness cost in customer satisfaction, and what should be fixed first?

**Tools:** SQL Server (SSMS, T-SQL), Power BI Desktop (DAX), Excel (Power Query, Data Model, DAX)

## Why I built this

I've worked in transportation and logistics as a driver, including intermodal and tanker, so I wanted to see whether late deliveries trace back to seller handling or to the carrier leg.

## Dashboard preview

![Overview](screenshots/01_overview.png)

![Lanes](screenshots/02_lanes.png)

![Findings](screenshots/03_findings.png)

A PDF copy is in `powerbi/olist_delivery_dashboard.pdf`.

## Key findings

- 6.8% of 96,470 delivered orders (6,534) arrived on a later date than promised, averaging 10.6 days late. Promised dates were padded by about 12 days on average, so this is a lenient standard.
- Late orders score 2.27 stars vs. 4.29 for on-time orders, about 2 stars lower. This is a correlation, not proof that lateness causes the drop.
- Lateness comes in bursts. Nov 2017, Feb 2018 and Mar 2018 had about 22% of orders but about 48% of late orders.
- São Paulo and Rio de Janeiro together account for about half of all late orders (27.9% and 22.9%). São Paulo's late rate is 4.5%, while Rio's is 12.1%: Rio has about 13% of orders but 23% of late ones.
- Four lanes rank in the top 12 on both late rate and late-order count (SP to RJ, SP to BA, SP to ES, SP to CE). They are about 13% of orders and about 27% of late orders. PR to RJ (12.0% late) just misses the cutoff.
- The delay is in the carrier leg, not seller handling. Seller handling is about 3 days in every lane checked. SP to RJ carrier transit is 12.8 days vs. 9.0 for SP to MG. Rio-to-Rio orders are only 4.7% late, which suggests the problem is the corridor into Rio, not delivery within it.
- Northeast destinations have the highest late rates (Alagoas 21.4%, Maranhão 17.4%, Sergipe 15.2%, Piauí 13.9%), consistent with long hauls from São Paulo. This is a hypothesis; the data has no distance field.

## Recommendations

1. Audit carrier and routing performance on the SP to RJ corridor first. Bringing it to the 6.8% average would mean about 600 fewer late orders (estimate), roughly 9% of all late orders.
2. Set promised delivery dates by lane. SP to RJ is promised only 2 days longer than SP to MG, but carrier transit runs about 3.8 days longer.
3. Plan buffer capacity ahead of peak periods, and watch the 3-month rolling late rate as an early warning.
4. Add carrier IDs to the order data so the audit can name which carriers are slow.

## Excel: lane promise-date calculator

`excel/olist_lane_promise_calculator.xlsx` turns recommendation #2 into a working tool. Pick a lane and an on-time target (90, 95 or 99%) to see the promise needed, the change vs the current promise, late orders avoided, and the on-time curve. A scorecard ranks lanes by days to add.

![Excel simulator](screenshots/04_excel_simulator.png)

![Excel scorecard](screenshots/05_excel_scorecard.png)

**Example result:** for SP to RJ (8,188 orders), a flat promise of 40 days is needed for 95% on time, about 13 days longer than the current average of 27. That would avoid about 756 late orders. A 90% target needs 31 days and 99% needs 58.

Built with SQL Server views, Power Query, the Excel Data Model with DAX measures, PivotTables and slicers, and dynamic-array formulas (LET, FILTER, SORTBY, XLOOKUP).

**Validation:** for SP to RJ, 40 / 31 / 58 days at 95 / 90 / 99% agree across SQL, DAX and Excel formulas, and all 71 lanes agree between DAX and Excel formulas at 95%.

**Limits:** longer promises may reduce sales, which this data cannot measure; high targets on small lanes depend on a few extreme deliveries; the workbook is a snapshot of aggregated counts.

## Data

[Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): about 100,000 orders across nine related tables, Sep 2016 to Aug 2018. I used the orders, order items, customers, sellers and reviews tables. The analysis covers delivered orders with a delivery date (96,470 of 99,441 orders). The monthly trend chart starts in January 2017, the first month with 500+ orders.

**License and attribution:** Dataset: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The data was filtered, joined and aggregated for this analysis. This project is a non-commercial portfolio piece, and the raw data files are not included in this repo. The Excel workbook contains aggregated lane counts only, not order-level rows.

**Definition of "late":** an order is late if it was delivered on a later calendar date than the promised date. Same-day deliveries count as on time.

**Data quality note:** My first version compared full timestamps. The promised date has no time of day, so it flagged 1,292 same-day deliveries as late (16.5% of the 7,826 orders it called late). I caught this by checking how many late orders arrived on the promised day, redefined late at the calendar-date level, and reran every query and the dashboard. The late rate went from 8.1% to 6.8%.

## Approach

- **Load and check (sql/00, sql/01).** Imported the CSVs into SQL Server, fixed a stray header row, trimmed the reviews file to the three columns needed, and verified row counts and date types.
- **Build views (sql/02).** `vw_order_delivery` (one row per delivered order, with lateness, delivery days, freight and review score), `vw_lane_orders` and `vw_lane_performance` (seller state to customer state, with promised, actual, seller handling and carrier transit days), and `vw_monthly_trend` (late rate with month-over-month change and a rolling 3-month average).
- **Analyze (sql/03).** Late rate overall and by state, how late late orders are, which months drive the problem, lane performance ranked by rate and by volume, review scores for late vs. on-time orders, and promised vs. actual days. Techniques: multi-table joins, CTEs, window functions (RANK, LAG, rolling AVG), conditional aggregation.
- **Visualize (powerbi/).** Three-page Power BI report connected to the SQL views, with DAX measures for delivered orders, late orders, late rate, average delivery days and average review score.
- **Model (sql/04, excel/).** Two aggregated views feed an Excel workbook with a promise-date simulator and a lane scorecard.
- **Design decisions:** An order can have several items, so item totals are aggregated per order before joining, to avoid inflating counts. In the lane analysis each order is counted once per lane, so orders with sellers in two states appear in both lanes. Lanes with fewer than 100 orders are excluded because their rates are too noisy.

## Limitations

- No carrier ID in the data, so the analysis shows where the delay occurs (carrier leg) but not which carrier is responsible.
- Seller handling = purchase to carrier pickup; carrier transit = pickup to delivery. The pickup date is the carrier hand-off date recorded in the data.
- Averages, not medians. A few very late orders pull the averages up.
- Delivered orders only (97% of orders). Canceled and undelivered orders are excluded.
- Historical Brazilian e-commerce data, 2016 to 2018.

## How to reproduce

1. Download the dataset from Kaggle. Create a database named `olistLogistics` in SQL Server.
2. Import each CSV with SSMS Import Flat File. Set date columns to datetime2 and allow nulls on columns that can be blank. For the reviews file, keep only review_id, order_id and review_score.
3. Run the scripts in `sql/` in order (00 to 03).
4. Rebuild the report in Power BI by connecting to the four views created in `sql/02_create_views.sql`.
5. For the Excel workbook, run `sql/04_excel_views.sql`, then in Excel use Data > New Query > From Database > From SQL Server Database to load the two views into the Data Model.

## Repository contents

- `sql/`: scripts 00 to 04 (04 builds the views behind the Excel workbook)
- `powerbi/`: PDF copy of the dashboard
- `excel/`: lane promise-date calculator workbook
- `screenshots/`: page images used above
