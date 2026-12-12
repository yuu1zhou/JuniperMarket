# JuniperMarket Retail Sales & Inventory Analytics

## Project Overview

This Power BI demo uses synthetic data to illustrate the sales and inventory reporting solution I built for a local maternity and baby retailer with 20+ stores.

- The weekly Power BI dashboard helps managers at midsize maternity and baby retailers see where sales have changed and which products need a closer look. 
- The cloud retail system was slow to query and export, and it kept sales orders, item-level sales, and inventory movements in separate reports. A single source-integrated model brings those records together so managers can trace a store-level sales trend to a category or product, review gross profit, and check how quickly stock is selling.

![Power BI Overview at the default filters for 2026, ISO weeks 1 through 49, showing net sales, store rankings, and sales by channel.](docs/images/overview-default.jpg)

## Role & Responsibility

As the lead of this independent data project, my role covered scoping, dashboard delivery, and the design of the weekly refresh. The work included three main responsibilities.

- **Requirements and metrics.** Worked with retail managers to identify the questions behind their weekly reviews, then defined what each data row represented and how each metric was calculated.
- **Data preparation and refresh.** Developed reusable Python and SQL scripts to combine exports, join datasets, reconcile amounts, and produce analysis-ready files for the weekly refresh.
- **Power BI development.** Built the analytical model and designed the interactive pages that connect store performance to category, product, and inventory detail.

## Workflow

1. Identify the business questions with retail managers.
2. Inventory the source reports and document export limits.
3. Define the data grain and metric calculations.
4. Combine the data and reconcile amounts using Python and SQL.
5. Build the Power BI model and interactive dashboard.
6. Establish the weekly refresh process.

### Dashboard data flow

The dashboard brings together three levels of detail. Item sales show which products sold, order totals show how much each transaction was worth, and daily closing balances show how many units remained at each store. The diagram traces the source reports, joins, and filters behind those three tables.

[![Dashboard data flow from retail exports to item sales, order totals, and daily inventory by store and SKU.](docs/images/dashboard-flow.png)](docs/images/dashboard-flow.png)

### Refresh automation

Each refresh starts with manual exports from the cloud portal. Python combines the exports and updates the MySQL tables. SQL joins the sales records and prepares daily inventory balances, which Python combines across quarterly files. Power Query loads the sales outputs into Power BI.

[![Refresh workflow showing the manual exports, Python updates, MySQL joins, quarterly inventory files, and Power Query imports.](docs/images/automation-flow.png)](docs/images/automation-flow.png)

## Example walkthrough: Tracing a widening sales gap

**Where did the sales shortfall build from Week 25 onward, and which products should a store manager check first?**

At **Medford 05**, **Demo Harbor Body Wash – Pack 2** and **Demo Cedar Body Wash – Pack 2** accounted for **64.6%** of the store’s Body Wash shortfall. Both went weeks without a sale while daily inventory records showed stock on hand. [Explore the public Power BI dashboard](https://app.powerbi.com/view?r=eyJrIjoiMjQ5NjQ0YjgtMTVkYy00M2NhLWJkZWQtNzc5MzFlYzI4OTY1IiwidCI6ImE0MjZlMGU1LWJhZTItNDQyMy05ZmI3LTM5NDdhYTA4NThhOSIsImMiOjEwfQ%3D%3D)

The comparison covers **June 15–November 6, 2026** and the same dates in 2025. June 15 marks the start of ISO Week 25. November 6 is the last date supported by the turnover and no-sales measures. The sales screenshots show **Weeks 25–44, through November 1**, the last complete week in the comparison. The inventory screenshots cover the full period through November 6.

### 1. Overview → Stores

On Overview, the cumulative net sales gap grew from **$12,989 at the end of Week 25** to **$76,662 at the end of Week 44**. The **YoY Sales Shortfall** column on Stores shows that all 10 locations contributed. Eugene 03 had the largest shortfall through Week 44. By November 6, **Corvallis 06 (12.3%)**, **Eugene 03 (12.0%)**, and **Beaverton 07 (11.6%)** accounted for the largest shares of the **$68,674** shortfall since June 15.

![Overview with all stores selected. The 2025 and 2026 cumulative sales lines diverge between ISO Weeks 25 and 44.](docs/images/walkthrough/overview.jpg)

![Stores ranked by year-over-year sales shortfall through Week 44. Eugene, Corvallis, and Beaverton are the first three rows.](docs/images/walkthrough/stores.jpg)

### 2. Stores → Categories

**Personal Care** had the largest department decline, down **$30.61k** through Week 44. By November 6, its sales were down **$32,242**, or **47.0%** of the chainwide shortfall. It also had the largest dollar decline in **six of the 10 stores**. The store breakdown shows a different pattern for Baby Care and Household. Eugene 03, Hillsboro 08, Corvallis 06, and Beaverton 07 accounted for **68.7%** of the Baby Care shortfall. Gresham 09, Salem 02, and Springfield 10 accounted for **41.0%** of the Household shortfall.

![Categories at the Week 44 checkpoint. The Sales by Department table shows Personal Care with the largest YoY Sales Shortfall, $30.61k.](docs/images/walkthrough/categories.jpg)

### 3. Categories → Brand & SKU

Within Personal Care, **Bath & Body → Body Wash** had the largest subcategory decline through November 6, down **$6,713.68**. **Medford 05** accounted for **$1,308.71**, the largest Body Wash decline of any store. For Medford’s Body Wash products, the **YoY Sales Shortfall** column on Brand & SKU shows the two largest declines. Harbor Pack 2 was down **$461.52** and Cedar Pack 2 was down **$383.78**. Both already led the decline in the Week 44 screenshot, when Cedar’s shortfall was **$368.79**.

![Brand & SKU filtered to Medford 05 and Body Wash. The Sales by SKU table shows the Week 44 shortfalls for Harbor Pack 2 and Cedar Pack 2.](docs/images/walkthrough/products.jpg)

### 4. Inventory Turnover → Inventory Lookup

At Medford, Harbor sold **22 units** over **June 15–November 6** and went **27 consecutive days without a sale** (June 15–July 11). Cedar sold **31 units** and went **21 consecutive days without a sale** (August 4–24). Inventory Lookup shows **11 units** at every daily close during Harbor’s streak and **3 units** during Cedar’s. Both products had valid, positive closing balances on **all 145 days**.

The turnover page shows average daily inventory of **18.6 units for Harbor** and **15.0 for Cedar**. The model contains two identical balance records per product per day at Medford, and the turnover measure sums both. Counting each daily close once gives **9.3** and **7.5 units**, respectively.

**Harbor is the first priority for a shelf and backroom check.** It had the larger sales decline and the longer stretch without a sale. If the physical count matches the recorded balance and Harbor is easy to find on the shelf, shelf placement and promotions are worth reviewing. The same checks apply to Cedar.

![Inventory Turnover for both Medford products over 145 days. Harbor shows 22 units sold and 18.6 average daily inventory. Cedar shows 31 and 15.0.](docs/images/walkthrough/turnover.jpg)

![Inventory Lookup for Harbor Body Wash Pack 2 at Medford 05. The first daily records of the no-sales streak show 11 units of ending inventory and a Valid status.](docs/images/walkthrough/lookup.jpg)
