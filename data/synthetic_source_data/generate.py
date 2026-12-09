"""Generate a fictional US retail dataset and its daily inventory snapshots."""

import argparse
import csv
import json
import random
from collections import Counter, defaultdict
from contextlib import ExitStack
from dataclasses import dataclass
from datetime import date, datetime, time, timedelta
from itertools import zip_longest
from pathlib import Path

from faker import Faker


SCHEMA = json.loads(Path(__file__).with_name("schema_map.json").read_text(encoding="utf-8"))
TOWNS = ("Portland", "Salem", "Eugene", "Bend", "Medford", "Corvallis", "Beaverton",
         "Hillsboro", "Gresham", "Springfield")
PRODUCT_TYPES = (
    ("Personal Care", "Oral Care", "Toothpaste"),
    ("Personal Care", "Oral Care", "Toothbrush"),
    ("Personal Care", "Oral Care", "Dental Floss"),
    ("Personal Care", "Hair Care", "Shampoo"),
    ("Personal Care", "Hair Care", "Conditioner"),
    ("Personal Care", "Bath & Body", "Body Wash"),
    ("Personal Care", "Bath & Body", "Hand Soap"),
    ("Household", "Paper Goods", "Paper Towels"),
    ("Household", "Paper Goods", "Facial Tissues"),
    ("Household", "Cleaning", "Dish Soap"),
    ("Household", "Cleaning", "Surface Cleaner"),
    ("Household", "Laundry", "Laundry Detergent"),
    ("Baby Care", "Diapering", "Baby Wipes"),
    ("Baby Care", "Diapering", "Diapers"),
    ("Baby Care", "Bath & Skin", "Baby Lotion"),
)
BRANDS = ("Demo Cedar", "Demo Harbor", "Demo Meadow", "Demo Summit", "Demo Grove")
CHANNEL_WEIGHTS = {"Retail Store": 64, "Web": 13, "Instacart": 8, "Uber Delivery": 6, "DoorDash": 9}
CHANNEL_FULFILLMENT = {
    "Retail Store": ("In Store", "Carry Out"),
    "Web": ("Pickup", "Store Pickup"),
    "Instacart": ("Delivery", "Delivery"),
    "Uber Delivery": ("Delivery", "Delivery"),
    "DoorDash": ("Delivery", "Delivery"),
}
DEMAND_SOFTENING_START = date(2026, 5, 1)
DEMAND_SOFTENING_END = date(2026, 11, 30)
STOCK_FIELDS = ("store_code", "product_code")
MATCH_FIELDS = ("store_code", "order_id", "product_code", "sku", "product_name", "sale_datetime",
                "is_gift", "quantity", "net_line_amount", "list_unit_price")


@dataclass(frozen=True)
class Product:
    code: str
    sku: str
    name: str
    department: str
    category: str
    subcategory: str
    variant: str
    brand: str
    supplier: str
    list_price: int
    cost: int
    supply_cost: int

    def fields(self):
        return {
            "product_code": self.code, "sku": self.sku, "product_name": self.name,
            "department": self.department, "category": self.category, "subcategory": self.subcategory,
            "variant": self.variant, "brand": self.brand, "preferred_supplier": self.supplier,
            "unit_of_measure": "Each", "product_line": self.category,
        }


@dataclass(frozen=True)
class Line:
    product: Product
    quantity: int
    discount_each: int = 0
    gift: bool = False

    @property
    def gross(self):
        return self.quantity * self.product.list_price

    @property
    def discount(self):
        return self.quantity * self.discount_each

    @property
    def net(self):
        return self.gross - self.discount

    @property
    def cost(self):
        return self.quantity * self.product.cost


def days(start, end):
    for offset in range((end - start).days + 1):
        yield start + timedelta(days=offset)


def demand_factor(day):
    if day < DEMAND_SOFTENING_START:
        return 1.0
    length = (DEMAND_SOFTENING_END - DEMAND_SOFTENING_START).days
    progress = min(1.0, (day - DEMAND_SOFTENING_START).days / length)
    return 0.92 - 0.15 * progress


def money(cents):
    whole, fraction = divmod(abs(cents), 100)
    return f"{'-' if cents < 0 else ''}{whole}.{fraction:02d}"


def cents(value):
    whole, fraction = value.lstrip('-').split('.')
    return (-1 if value.startswith('-') else 1) * (int(whole) * 100 + int(fraction))


def stamp(day, hour, offset=0):
    return (datetime.combine(day, time(hour)) + timedelta(seconds=offset)).isoformat(sep=" ")


def write(writer, fields):
    writer.writerow({column: fields.get(column, "") for column in writer.fieldnames})


def product_catalog(rng, count):
    products = []
    for i in range(count):
        department, category, subcategory = PRODUCT_TYPES[i % len(PRODUCT_TYPES)]
        brand = BRANDS[(i // len(PRODUCT_TYPES)) % len(BRANDS)]
        variant = f"Pack {1 + i // (len(PRODUCT_TYPES) * len(BRANDS))}"
        price = rng.randint(3, 32) * 100 + 99
        cost = price * rng.randint(43, 76) // 100
        products.append(Product(f"US-P{i+1:05d}", f"US-SKU{i+1:05d}",
                                f"{brand} {subcategory} - {variant}", department, category,
                                subcategory, variant, brand, f"{brand} Distribution", price, cost,
                                cost * rng.randint(74, 96) // 100))
    return products


def write_order(writers, store, order_id, when, kind, lines, member, channel,
                associate, original=None):
    is_return = kind == "Return"
    canceled = kind == "Canceled"
    complete = kind == "Completed"
    gross = sum(line.gross for line in lines)
    net = sum(line.net for line in lines)
    cost = sum(line.cost for line in lines)
    gift_discount = sum(line.discount for line in lines if line.gift)
    promo_discount = gross - net - gift_discount
    amount_due = 0 if canceled else net
    online = channel != "Retail Store"
    payment = "Visa" if online and store["tender"] == "Cash" else store["tender"]
    order_type, fulfillment = CHANNEL_FULFILLMENT[channel]
    sale_type = "Return" if is_return else "Sale"
    order_promotion = "Weekend Essentials" if promo_discount else ""
    common = {
        "store_code": store["store_code"], "store_name": store["store_name"],
        "store_type": "Retail Store", "order_id": order_id, "sale_type": sale_type,
        "function_type": "Online Checkout" if online else "Point of Sale", "order_type": order_type,
        "sales_channel": channel, "channel_type": "Online" if online else "Offline",
        "original_order_id": original["order_id"] if original else "",
        "payment_status": "Refunded" if is_return else "Voided" if canceled else "Paid",
        "order_status": kind, "sale_datetime": when, "posting_datetime": when,
        "order_promotion": order_promotion, "fulfillment_method": fulfillment,
        "loyalty_id": member[0], "member_name": member[1], "loyalty_tier": member[2],
    }
    order = {
        **common, "document_type": sale_type, "accepted_datetime": when, "amount_due": money(amount_due),
        "amount_paid": money(amount_due), "payment_method": "" if canceled else f"{payment}:{money(amount_due)}",
        "amount_paid_excluding_points_stored_value_and_vouchers": money(amount_due),
        "physical_voucher_payment": "0.00", "stored_value_payment": "0.00", "points_payment": "0.00",
        "shipping_fee": "0.00", "cost_amount": money(cost), "gross_profit": money(net - cost),
        "unpaid_amount": "0.00", "merchandise_sales_excluding_reward_items": money(net),
        "tax_amount": "0.00", "refunded_tax_amount": "0.00", "order_associate": associate,
        "gross_sales": money(gross), "discount_total": money(gross - net), "net_merchandise_sales": money(net),
        "product_promotion_discount_total": money(promo_discount), "gift_discount": money(gift_discount),
        "order_promotion_discount": "0.00", "order_manual_discount": "0.00", "product_manual_discount": "0.00",
        "order_coupon_discount": "0.00", "product_coupon_discount": "0.00", "discount_variance": "0.00",
        "created_by": associate,
    }
    write(writers["sales_by_order"], order)
    for line in lines:
        product = line.product
        signed_delivered = line.quantity if complete else 0
        promo = "Weekend Essentials" if line.discount_each and not line.gift else ""
        discount_type = "Gift" if line.gift else "Promotion" if promo else ""
        shared = {
            **common, **product.fields(), "sales_associate_id": store["associate_id"],
            "sales_associate": associate, "cashier_id": store["associate_id"], "cashier_name": associate,
            "quantity": line.quantity, "delivered_quantity": signed_delivered, "undelivered_quantity": 0,
            "list_unit_price": money(product.list_price), "sale_unit_price": money(product.list_price - line.discount_each),
            "net_line_amount": money(line.net), "is_gift": "Yes" if line.gift else "No",
            "line_discount_type": discount_type, "product_promotion": promo,
        }
        supply_cost = line.quantity * product.supply_cost
        retail = {
            **shared, "catalog_unit_cost": money(product.cost), "supply_chain_unit_cost": money(product.supply_cost),
            "supply_chain_line_cost": money(supply_cost), "supply_chain_gross_profit": money(line.net - supply_cost),
            "store_unit_cost": money(product.cost), "store_line_cost": money(line.cost),
            "store_gross_profit": money(line.net - line.cost), "line_discount": money(line.discount),
            "stored_value_discount": "0.00", "coupon_cost": "0.00", "coupon_discount": "0.00",
            "sales_including_coupon": money(line.net),
        }
        reference = original or order
        standard = {
            **shared, "region": "Pacific Northwest",
            "original_shipping_fee": reference["shipping_fee"], "original_amount_due": reference["amount_due"],
            "original_amount_due_excluding_reward_items": reference["amount_due"], "original_amount_paid": reference["amount_paid"],
            "online_alias": product.name, "product_class": "Merchandise",
            "unit_cost": money(product.cost), "gross_sales": money(line.gross), "discount_total": money(line.discount),
            "product_promotion_discount": money(line.discount if not line.gift else 0),
            "allocated_order_promotion_discount": "0.00", "gift_discount": money(line.discount if line.gift else 0),
            "order_coupon_discount": "0.00", "product_coupon_discount": "0.00", "coupon_discount": "0.00",
            "discount_variance": "0.00", "cost_amount": money(line.cost), "gross_profit": money(line.net - line.cost),
            "returned_quantity": -line.quantity if is_return else 0,
        }
        write(writers["retail_sales_detail"], retail)
        write(writers["sales_by_product"], standard)
    return order


class Inventory:
    def __init__(self, rng, writer, export_start):
        self.rng = rng
        self.writer = writer
        self.export_start = export_start
        self.balances = {}
        self.movement_number = 0

    def record(self, store, product, when, kind, delta=0, source_id="", voided=False):
        key = (store["store_code"], product.code)
        after = self.balances.setdefault(key, self.rng.randint(2, 16)) if kind == "Opening Balance" else self.balances[key] + delta
        if not voided:
            self.balances[key] = after
        if when[:10] < self.export_start.isoformat():
            return
        self.movement_number += 1
        inbound = max(delta, 0)
        outbound = max(-delta, 0)
        fields = {
            **product.fields(), "store_code": key[0], "store_name": store["store_name"], "store_type": "Retail Store",
            "movement_type_code": {"Opening Balance": "OPEN", "Supplier Receipt": "RECV", "Sale": "SALE",
                                   "Customer Return": "RETN"}[kind],
            "movement_group": "Opening" if kind == "Opening Balance" else "Inbound" if inbound else "Outbound",
            "movement_type": kind, "document_type": "Stock Snapshot" if kind == "Opening Balance" else "Stock Receipt" if inbound else "Stock Issue",
            "posting_datetime": when, "movement_datetime": when, "operation_datetime": when,
            "movement_quantity": delta, "balance_after": after, "document_id": f"US-MOV{self.movement_number:09d}",
            "source_document_id": source_id, "status": "Voided" if voided else "Completed", "operating_department": "Store Operations",
            "inbound_quantity": inbound, "outbound_quantity": outbound, "inbound_cost_value": money(inbound * product.cost),
            "outbound_cost_value": money(outbound * product.cost), "inbound_retail_value": money(inbound * product.list_price),
            "outbound_retail_value": money(outbound * product.list_price), "unit_cost": money(product.cost),
            "unit_cost_excluding_tax": money(product.cost), "list_price_excluding_tax": money(product.list_price),
            "inventory_cost_value": money(after * product.cost), "tax_rate": "0.00",
            "inventory_cost_excluding_tax": money(after * product.cost), "inventory_retail_value": money(after * product.list_price),
            "inventory_retail_excluding_tax": money(after * product.list_price), "created_by": store["associate"],
        }
        write(self.writer, fields)


def simulate(args, writers, observe):
    faker = Faker("en_US")
    faker.seed_instance(args.seed)
    rng = random.Random(args.seed)
    demand_rng = random.Random(f"order volume/{args.seed}")
    products = product_catalog(rng, args.products)
    stores = []
    members = [(f"US-MEMBER{i:05d}", faker.name(), rng.choice(("Basic", "Plus", "Premier")))
               for i in range(1, args.stores * 90 + 1)]
    assortments = {}
    for i in range(args.stores):
        town = TOWNS[i % len(TOWNS)]
        code = f"US-ST{i+1:04d}"
        stores.append({"store_code": code, "store_name": f"Juniper Demo Market - {town} {i+1:02d}",
                       "associate_id": f"US-EMP{i+1:04d}", "associate": faker.name()})
        size = min(len(products), max(8, min(65, len(products) // 2)))
        anchor = i * size
        assortments[code] = [products[(anchor + j) % len(products)] for j in range(size)]
    inventory = Inventory(rng, writers["inventory_movements"], args.inventory_start)
    order_number = 0
    returns = defaultdict(list)
    start = min(args.sales_start, args.inventory_start)
    for day in days(start, args.end):
        retention = demand_factor(day)
        for store in stores:
            store_code = store["store_code"]
            assortment = assortments[store_code]
            if day in (start, args.inventory_start):
                for product in assortment:
                    inventory.record(store, product, stamp(day, 6), "Opening Balance")
            for j, product in enumerate(assortment):
                if inventory.balances[(store_code, product.code)] <= 2 and day.weekday() in (0, 3):
                    inventory.record(store, product, stamp(day, 7, j), "Supplier Receipt", rng.randint(5, 15))
            if day < args.sales_start:
                continue
            for j, (original, line, member, channel, tender) in enumerate(returns.pop((day, store_code), [])):
                order_number += 1
                order_id = f"US-ORD{order_number:09d}"
                when = stamp(day, 9, j)
                returned = Line(line.product, -line.quantity, line.discount_each)
                write_order(writers, {**store, "tender": tender}, order_id, when, "Return", [returned], member,
                            channel, store["associate"], original)
                inventory.record(store, line.product, when, "Customer Return", line.quantity, order_id)
            weekend = day.weekday() >= 5
            order_count = rng.randint(max(1, args.orders_per_store_day - 2), args.orders_per_store_day + 2) + weekend
            if retention < 1:
                target = order_count * retention
                rounded = int(target)
                order_count = max(1, rounded + (demand_rng.random() < target - rounded))
            for j in range(order_count):
                order_number += 1
                order_id = f"US-ORD{order_number:09d}"
                when = stamp(day, 10, j * max(1, 36000 // order_count))
                member = rng.choice(members) if rng.random() < 0.66 else ("", "", "")
                channel = rng.choices(tuple(CHANNEL_WEIGHTS), tuple(CHANNEL_WEIGHTS.values()))[0]
                tender = rng.choices(("Visa", "Debit Card", "Cash", "Apple Pay"), (42, 30, 15, 13))[0]
                canceled = rng.random() < 0.025
                candidates = [p for p in assortment if inventory.balances[(store_code, p.code)] > 0]
                if not candidates:
                    continue
                basket = list(dict.fromkeys(rng.choices(candidates, weights=range(len(candidates), 0, -1),
                                                       k=rng.randint(1, 4))))
                lines = []
                for position, product in enumerate(basket):
                    available = inventory.balances[(store_code, product.code)]
                    quantity = min(available, rng.choices((1, 2, 3), (78, 18, 4))[0])
                    gift = position > 0 and rng.random() < 0.035
                    discount = product.list_price if gift else product.list_price // 10 if weekend and member[0] and rng.random() < 0.32 else 0
                    lines.append(Line(product, quantity, discount, gift))
                order = write_order(writers, {**store, "tender": tender}, order_id, when,
                                    "Canceled" if canceled else "Completed", lines, member, channel, store["associate"])
                if canceled:
                    if rng.random() < 0.12:
                        line = lines[0]
                        inventory.record(store, line.product, when, "Sale", -line.quantity, order_id, voided=True)
                    continue
                for line in lines:
                    inventory.record(store, line.product, when, "Sale", -line.quantity, order_id)
                return_day = day + timedelta(days=rng.randint(3, 14))
                if return_day <= args.end and rng.random() < 0.024:
                    returns[(return_day, store_code)].append((order, lines[0], member, channel, tender))
        if day >= args.inventory_start:
            observe(day.isoformat(), inventory.balances)


def read_rows(path):
    with path.open(encoding="utf-8-sig", newline="") as file:
        yield from csv.DictReader(file)


def rebuild_inventory(out, start, end, expected):
    by_code = defaultdict(lambda: defaultdict(set))
    names = {}
    sales_movement = Counter()
    movement_statuses = Counter()
    for row in read_rows(out / "inventory_movements.csv"):
        movement_statuses[row["status"]] += 1
        if row["status"] != "Completed":
            continue
        key = tuple(row[column] for column in STOCK_FIELDS)
        when = row["movement_datetime"]
        balance = int(row["balance_after"]) if row["balance_after"] else None
        delta = int(row["inbound_quantity"]) - int(row["outbound_quantity"])
        assert delta == int(row["movement_quantity"]), (key, when)
        by_code[key][when].add((balance, None if balance is None else balance - delta))
        names[key] = max(names.get(key, ("", "", "")), (when, row["store_name"], row["product_name"]))
        if row["source_document_id"]:
            sales_movement[row["source_document_id"], *key] += delta
    date_labels = [day.isoformat() for day in days(start, end)]
    by_name = defaultdict(lambda: [0, 0])
    for key, timeline in by_code.items():
        per_day = {}
        known_balance = None
        for when, events in sorted(timeline.items()):
            balances = {event[0] for event in events}
            previous = {event[1] for event in events}
            if known_balance is not None and len(previous) == 1 and None not in previous:
                assert known_balance == next(iter(previous)), (key, when)
            if not per_day:
                start_balance = next(iter(previous)) if len(previous) == 1 else None
            known_balance = next(iter(balances)) if len(balances) == 1 else None
            per_day[when[:10]] = known_balance
        balance = start_balance
        _, store_name, product_name = names[key]
        for day in date_labels:
            balance = per_day.get(day, balance)
            assert balance == expected[day, *key], (day, key, balance)
            total = by_name[day, store_name, product_name]
            total[0] += balance if balance is not None else 0
            total[1] += balance is None
    with (out / "daily_ending_inventory.csv").open("w", encoding="utf-8-sig", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=SCHEMA["daily_ending_inventory"])
        writer.writeheader()
        for (day, store_name, product_name), (balance, unknown_count) in sorted(by_name.items()):
            writer.writerow({"date": day, "store_name": store_name, "product_name": product_name,
                             "ending_quantity": "" if unknown_count else balance, "ambiguous_product_code_count": unknown_count})
    return sales_movement, movement_statuses, len(by_name), sum(value == [0, 0] for value in by_name.values())


def verify_sales(out, inventory_start, movements):
    totals = defaultdict(lambda: [0] * 4)
    order_channels = {}
    detail_keys = set()
    gifts = 0
    checks = Counter()
    for left, right in zip_longest(read_rows(out / "retail_sales_detail.csv"), read_rows(out / "sales_by_product.csv")):
        assert left is not None and right is not None, "Sales detail row count mismatch"
        key = tuple(left[name] for name in MATCH_FIELDS)
        assert key == tuple(right[name] for name in MATCH_FIELDS), key
        assert key not in detail_keys, key
        detail_keys.add(key)
        qty = int(right["quantity"])
        gross = cents(right["gross_sales"])
        discount = cents(right["discount_total"])
        net = cents(left["net_line_amount"])
        cost = cents(left["store_line_cost"])
        assert gross == cents(right["list_unit_price"]) * qty and gross - discount == net, key
        assert net - cost == cents(left["store_gross_profit"]) == cents(right["gross_profit"]), key
        assert net - cents(left["supply_chain_line_cost"]) == cents(left["supply_chain_gross_profit"]), key
        order_key = (left["store_code"], left["order_id"])
        channel = left["sales_channel"]
        assert channel in CHANNEL_WEIGHTS and channel == right["sales_channel"], key
        expected_type = "Offline" if channel == "Retail Store" else "Online"
        assert left["channel_type"] == right["channel_type"] == expected_type, key
        assert order_channels.setdefault(order_key, (channel, expected_type)) == (channel, expected_type), order_key
        sums = totals[order_key]
        sums[0] += gross
        sums[1] += discount
        sums[2] += net
        sums[3] += cost
        is_active = left["order_status"] != "Canceled"
        if left["sale_datetime"][:10] >= inventory_start.isoformat():
            movement_key = (left["order_id"], left["store_code"], left["product_code"])
            assert movements.pop(movement_key, 0) == (-qty if is_active else 0), key
            checks["sales_lines_with_stock_check"] += 1
        gifts += left["is_gift"] == "Yes"
    assert not movements, "Completed sales movements without a matching order line"
    statuses = Counter()
    completed_by_channel = Counter()
    completed_sales_by_month = Counter()
    seen_orders = {}
    for row in read_rows(out / "sales_by_order.csv"):
        order_id = row["order_id"]
        assert order_id not in seen_orders, order_id
        status = row["order_status"]
        channel = (row["sales_channel"], row["channel_type"])
        if status == "Return":
            assert seen_orders[row["original_order_id"]] == (row["store_code"], "Completed", channel), order_id
        seen_orders[order_id] = (row["store_code"], status, channel)
        totals_key = (row["store_code"], order_id)
        assert order_channels.pop(totals_key) == channel, order_id
        gross, discount, net, cost = totals.pop(totals_key)
        assert [cents(row[k]) for k in ("gross_sales", "discount_total", "net_merchandise_sales", "cost_amount")] == [gross, discount, net, cost], order_id
        assert cents(row["gross_profit"]) == net - cost, order_id
        assert cents(row["amount_paid"]) == (0 if status == "Canceled" else net), order_id
        statuses[status] += 1
        if status == "Completed":
            completed_by_channel[channel[0]] += 1
            completed_sales_by_month[row["sale_datetime"][:7]] += net
    assert not totals, "Sales detail without an order header"
    return {"composite_key_matches": len(detail_keys), "orders_by_status": dict(statuses),
            "completed_orders_by_channel": dict(sorted(completed_by_channel.items())),
            "completed_net_sales_by_month_usd": {month: money(net) for month, net in sorted(completed_sales_by_month.items())},
            "gift_lines": gifts, **checks}


def date_coverage(out, sales_start, inventory_start, end):
    date_columns = {
        "retail_sales_detail": ("sale_datetime", sales_start),
        "sales_by_product": ("sale_datetime", sales_start),
        "sales_by_order": ("sale_datetime", sales_start),
        "inventory_movements": ("movement_datetime", inventory_start),
        "daily_ending_inventory": ("date", inventory_start),
    }
    coverage = {}
    for table, (column, start) in date_columns.items():
        observed = {row[column][:10] for row in read_rows(out / f"{table}.csv")}
        expected = {day.isoformat() for day in days(start, end)}
        coverage[table] = {
            "first_date": min(observed, default=None),
            "last_date": max(observed, default=None),
            "covered_days": len(observed),
            "missing_dates": sorted(expected - observed),
            "out_of_range_dates": sorted(observed - expected),
        }
    return coverage


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=Path(__file__).with_name("data"))
    parser.add_argument("--seed", type=int, default=20261106)
    parser.add_argument("--sales-start", type=date.fromisoformat, default=date(2025, 1, 1))
    parser.add_argument("--inventory-start", type=date.fromisoformat, default=date(2026, 1, 1))
    parser.add_argument("--end", type=date.fromisoformat, default=date(2026, 11, 30))
    parser.add_argument("--stores", type=int, default=10)
    parser.add_argument("--products", type=int, default=200)
    parser.add_argument("--orders-per-store-day", type=int, default=5)
    args = parser.parse_args()
    if max(args.sales_start, args.inventory_start) > args.end:
        parser.error("Both starting dates must be on or before the end date.")
    if args.stores < 1 or not 1 <= args.products <= 99999 or not 1 <= args.orders_per_store_day <= 200:
        parser.error("Use at least one store, 1–99999 products, and 1–200 daily orders per store.")
    if args.out.exists() and (not args.out.is_dir() or any(args.out.iterdir())):
        parser.error("Choose a new or empty output directory.")
    args.out.mkdir(parents=True, exist_ok=True)
    snapshots = {}

    def observe(day, balances):
        snapshots.update({(day, *key): value for key, value in balances.items()})

    with ExitStack() as stack:
        writers = {}
        for table in SCHEMA:
            if table == "daily_ending_inventory":
                continue
            file = stack.enter_context((args.out / f"{table}.csv").open("w", encoding="utf-8-sig", newline=""))
            writer = csv.DictWriter(file, fieldnames=SCHEMA[table])
            writer.writeheader()
            writers[table] = writer
        simulate(args, writers, observe)
    movements, movement_statuses, inventory_rows, zero_stock = rebuild_inventory(
        args.out, args.inventory_start, args.end, snapshots)
    report = verify_sales(args.out, args.inventory_start, movements)
    report.update({"inventory_movements_by_status": dict(movement_statuses), "daily_inventory_rows": inventory_rows,
                   "zero_stock_snapshots": zero_stock, "currency": "USD", "timezone": "America/Los_Angeles",
                   "sales_start": str(args.sales_start), "inventory_start": str(args.inventory_start), "end": str(args.end),
                   "stores_configured": args.stores, "products_configured": args.products, "seed": args.seed})
    report["date_coverage"] = date_coverage(args.out, args.sales_start, args.inventory_start, args.end)
    (args.out / "validation.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
