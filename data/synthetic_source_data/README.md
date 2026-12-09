# Juniper Demo Market

This fictional Oregon retailer sells personal care, household, and baby products. The data uses English headers and labels, US dollars, and Pacific local timestamps (`YYYY-MM-DD HH:MM:SS`). Amounts have two decimal places. The demo uses zero tax and leaves phone numbers, street addresses, and unused fields empty. Names are generated with Faker `en_US`. The generator reads the accompanying schema map and creates the data from scratch.

## Files

| CSV | Columns | Row grain |
| --- | ---: | --- |
| `retail_sales_detail.csv` | 64 | One item line on an order, with store and supply-chain costs |
| `sales_by_product.csv` | 86 | One item line on an order, with gross sales and discounts |
| `sales_by_order.csv` | 79 | One order, with merchandise totals, sales channel, and payment |
| `inventory_movements.csv` | 48 | One inventory event per store and product |
| `daily_ending_inventory.csv` | 5 | Derived daily balance per store name and product name |

Sales run from January 1, 2025 through November 30, 2026. Exported movements and inventory snapshots run from January 1, 2026 through November 30, 2026. Both endpoints are included. The movement file begins with an opening balance for each stocked store–product pair. Sales reduce stock, returns restore it, supplier receipts replenish it, and voided movements are excluded from the daily balance. Sales and return records use signed quantities and amounts. Canceled orders retain the quoted merchandise totals and have zero payment. Daily snapshots use the latest effective balance each day and carry it forward on days without movement.

Starting May 1, 2026, simulated order volume gradually declines. This produces a widening gap in comparable year-to-date sales while allowing daily and monthly variation. The sales scenario changes order volume. Product prices and cost rules follow the same catalog.

Each sales export has `sales_channel` and `channel_type`. `Web`, `Instacart`, `Uber Delivery`, and `DoorDash` are `Online`. `Retail Store` is `Offline`. An order and its item lines share the same channel, and a return retains its original order's channel. `payment_method` records tender for reconciliation.

`schema_map.json` maps the English fields to their source labels, including the synthetic channel fields. All CSVs use UTF-8 with a byte order mark. The three sales tables must include the new channel columns when loaded into MySQL for the matching SQL to run.

## Reproduce

Run these commands from this directory with Python 3.10 or later. `--out` accepts a new or empty directory. Run `python generate.py --help` for available settings.

```powershell
python -m pip install -r requirements.txt
python generate.py --out .\reproduced
```

The generator validates the exported files and writes `validation.json`. The checks cover the sales composite key, unique orders, return-to-original-order links, amounts and gross profit, signed inventory movement per sales line, daily balances reconstructed from the exported movements, and observed date coverage in every CSV.
