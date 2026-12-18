**Tech Stack:** Python (pandas, SQLAlchemy), MySQL, Power BI (DAX, Power Query M, Semantic Modeling)

# JuniperMarket Retail Sales & Inventory Analytics

## Project Overview

This Power BI demo uses synthetic data to illustrate the sales and inventory reporting solution I built for a local maternity and baby retailer with 20+ stores.

- The weekly Power BI dashboard helps managers at midsize maternity and baby retailers see where sales have changed and which products need a closer look. 
- The cloud retail system was slow to query and export, and it kept sales orders, item-level sales, and inventory movements in separate reports. A single source-integrated model brings those records together so managers can trace a store-level sales trend to a category or product, review gross profit, and check how quickly stock is selling.

![Overview at the default 2026 filters, ISO Weeks 1–49. Net sales through November 30 are $834.01k, down 9.9% year over year.](docs/images/overview-default.jpg)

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

At **Medford 05**, **Demo Harbor Body Wash – Pack 2** and **Demo Cedar Body Wash – Pack 2** accounted for **64.6%** of the store’s Body Wash shortfall. Both went weeks without a sale while daily inventory records showed stock on hand. [Explore the public Power BI dashboard](https://app.powerbi.com/view?r=eyJrIjoiZmNjNDAyYjItOTFkNy00OWFlLWFmYzgtZDU3YjE3OWM0NjBjIiwidCI6ImE0MjZlMGU1LWJhZTItNDQyMy05ZmI3LTM5NDdhYTA4NThhOSIsImMiOjEwfQ%3D%3D)

The walkthrough compares **June 15–November 6, 2026** with the same dates in 2025. The sales screenshots cover **ISO Weeks 25–44** (June 15–November 1), the 20 complete weeks in that window. The inventory screenshots include the final five days through November 6.

### 1. Overview → Stores

On Overview, the **year-to-date net sales gap** widened from **$9,954 at the end of Week 25** to **$73,100 at the end of Week 44**. The Stores table isolates the change during Weeks 25–44. All 10 stores contributed to the **$64,331** shortfall over those weeks, with **Eugene 03** accounting for the largest share.

Including November 2–6 brings the shortfall since June 15 to **$68,674**. The three largest contributors over that period were **Corvallis 06 (12.3%)**, **Eugene 03 (12.0%)**, and **Beaverton 07 (11.6%)**.

![Overview for Weeks 25–44. The gap between the 2025 and 2026 cumulative net sales lines widens over the selected weeks.](docs/images/walkthrough/overview.jpg)

![Stores ranked by YoY Sales Shortfall for Weeks 25–44, with Eugene 03 first and its monthly sales and order trends below.](docs/images/walkthrough/stores.jpg)

### 2. Stores → Categories

In the **Sales by Department** table, **Personal Care** had the largest decline through Week 44, down **$30.61k**. The table compares matching calendar dates, while the waterfall above compares matching ISO weeks.

Through November 6, Personal Care accounted for **$32,242**, or **47.0%** of the chainwide shortfall. It had the largest dollar decline in **six of the 10 stores**. Four stores (Eugene 03, Hillsboro 08, Corvallis 06, and Beaverton 07) accounted for **68.7%** of the Baby Care shortfall. Three stores (Gresham 09, Salem 02, and Springfield 10) accounted for **41.0%** of the Household shortfall.

![Categories for Weeks 25–44. Personal Care leads the YoY Sales Shortfall column in the Sales by Department table at $30.61k.](docs/images/walkthrough/categories.jpg)

### 3. Categories → Brand & SKU

Within Personal Care, **Bath & Body → Body Wash** had the largest subcategory decline through November 6, down **$6,713.68**. **Medford 05** accounted for **$1,308.71**, the largest Body Wash decline of any store.

The **Sales by SKU** table shows that Harbor Pack 2 and Cedar Pack 2 already had the two largest shortfalls at Medford through Week 44, at **$461.52** and **$368.79**. By November 6, Harbor’s shortfall was unchanged and Cedar’s had reached **$383.78**. Together they accounted for **$845.30** of the store’s Body Wash decline.

![Brand & SKU filtered to Medford 05 and Body Wash. The Week 44 shortfalls are $461.52 for Harbor Pack 2 and $368.79 for Cedar Pack 2.](docs/images/walkthrough/products.jpg)

### 4. Inventory Turnover → Inventory Lookup

At Medford 05, **Inventory Turnover** shows that Harbor sold **22 units** and averaged **9.3 units** on hand per day from June 15 through November 6. Cedar sold **31 units** and averaged **7.5 units** on hand.

**Inventory Lookup** shows valid, positive closing balances for both products on **all 145 days**, including their longest stretches without a sale.

| Product | Longest stretch without a sale | Ending inventory each day during that stretch |
| --- | --- | ---: |
| Harbor Pack 2 | 27 days (June 15–July 11) | 11 units |
| Cedar Pack 2 | 21 days (August 4–24) | 3 units |

**Check Harbor first.** It had the larger sales decline and the longer stretch without a sale. Positive closing balances leave open the possibility that stock stayed in the backroom or was hard to find on the shelf. The first step is to compare the shelf and backroom counts with the recorded balance. If the counts agree and the product is easy to find, review placement and promotions. The same checks apply to Cedar.

![Inventory Turnover at Medford 05 over 145 days. Harbor sold 22 units and averaged 9.3 units on hand. Cedar sold 31 and averaged 7.5.](docs/images/walkthrough/turnover.jpg)

![Inventory Lookup at Medford 05. Harbor Pack 2 closed each day from June 15 through July 11 with 11 units and a Valid status.](docs/images/walkthrough/lookup.jpg)
