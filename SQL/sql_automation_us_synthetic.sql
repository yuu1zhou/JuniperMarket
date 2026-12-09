-- MySQL 8.0 | Juniper Demo Market synthetic data
-- The four imported source tables are read only.
-- The final four result sets are the daily ending inventory batches.
-- The rebuild step replaces the persisted inventory interval table.

USE `hrs_us_data_sythetic`;

# step: Order-level sales export

with t1 as (
select `store_type`,`store_code`,`store_name`,`order_id`,`sale_type`,`function_type`,`order_type`,
`sales_channel`,`channel_type`,
`payment_status`,`order_status`,
CAST(`sale_datetime` AS DATETIME) `sale_datetime`,
`sales_associate_id`,`sales_associate`,
`cashier_name`,`sales_rep`,`product_code`,`sku`,`product_name`,`product_line`,`brand`,
`preferred_supplier`,`department`,`category`,`subcategory`,`quantity`,
`delivered_quantity`,`undelivered_quantity`,`list_unit_price`,`sale_unit_price`,`net_line_amount`,`catalog_unit_cost`,`supply_chain_unit_cost`,
`supply_chain_line_cost`,`supply_chain_gross_profit`,`store_unit_cost`,`store_line_cost`,`store_gross_profit`,`line_discount_type`,
`line_discount`,`coupon_discount`,`sales_including_coupon`,`is_gift`,
`line_notes`,`order_notes`,`loyalty_id`,`member_name`,`member_phone`,`assigned_associate`,`loyalty_tier`,
`order_promotion`,`product_promotion`
from `hrs_us_data_sythetic`.`retail_sales_detail`
where `sale_type` != 'Return' and `order_status` not in ('Canceled', 'Return')
and NULLIF(TRIM(`department`), '') IS NOT NULL and NULLIF(TRIM(`brand`), '') IS NOT NULL and NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

aggregated as (
select `store_name`, `order_id`, min(`sale_datetime`) `sale_datetime`,
group_concat(distinct `sale_type` separator '|') `sale_type`,
group_concat(distinct `function_type` separator '|') `function_type`,
group_concat(distinct `order_type` separator '|') `order_type`,
group_concat(distinct `payment_status` separator '|') `payment_status`,
group_concat(distinct `order_status` separator '|') `order_status`,
group_concat(distinct `sales_associate_id` separator '|') `sales_associate_id`,
group_concat(distinct `sales_associate` separator '|') `sales_associate`,
group_concat(distinct `cashier_name` separator '|') `cashier_name`,
group_concat(distinct `sales_rep` separator '|') `sales_rep`,
group_concat(distinct `product_name` separator '|') `product_name`,
group_concat(distinct `brand` separator '|') `brand`,
group_concat(distinct `preferred_supplier` separator '|') `preferred_supplier`,
group_concat(distinct `department` separator '|') `department`,
group_concat(distinct `category` separator '|') `category`,
group_concat(distinct `subcategory` separator '|') `subcategory`,

-- Exclude non-merchandise departments from item and department metrics.
sum(`quantity`) `total_quantity`,
(
sum(case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `delivered_quantity` else 0 end) +
sum(case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `undelivered_quantity` else 0 end)
) `order_item_quantity`,
count(distinct case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `department` end) `order_department_count`,
avg(case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `list_unit_price`else 0 end) `average_list_unit_price`,
SUM(CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4))) `net_line_amount`,
SUM(CAST(NULLIF(TRIM(`supply_chain_line_cost`), '') AS DECIMAL(18, 4))) `supply_chain_line_cost`,
SUM(CAST(NULLIF(TRIM(`supply_chain_gross_profit`), '') AS DECIMAL(18, 4))) `supply_chain_gross_profit`,
SUM(CAST(NULLIF(TRIM(`store_line_cost`), '') AS DECIMAL(18, 4))) `store_line_cost`,
SUM(CAST(NULLIF(TRIM(`store_gross_profit`), '') AS DECIMAL(18, 4))) `store_gross_profit`,
group_concat(distinct `line_discount_type` separator '|') `order_line_discount_types`,
SUM(CAST(NULLIF(TRIM(`line_discount`), '') AS DECIMAL(18, 4))) `line_discount`,
SUM(CAST(NULLIF(TRIM(`coupon_discount`), '') AS DECIMAL(18, 4))) `coupon_discount`,
SUM(CAST(NULLIF(TRIM(`sales_including_coupon`), '') AS DECIMAL(18, 4))) `sales_including_coupon`,
if(sum(case when `is_gift` = 'Yes' then 1 else 0 end) >0, 'Has Gift', 'No Gift') `order_has_gift`,
group_concat(distinct `order_promotion` separator '|') `order_promotion`,
group_concat(distinct `product_promotion` separator '|') `product_promotion`
from t1
group by `store_name`, `order_id`
),
t4 as (
select `store_code`, `store_name`, `order_id`, `original_order_id`, `delivery_order_id`, `document_type`, `function_type`, `order_type`, `payment_status`, `order_status`,
CAST(`sale_datetime` AS DATETIME) `sale_datetime`,
`order_promotion`, `amount_due`, `amount_paid`, `payment_method`,
`sales_channel`,`channel_type`,
`amount_paid_excluding_points_stored_value_and_vouchers`, `physical_voucher_payment`, `points_payment`, `cost_amount`, `gross_profit`, `unpaid_amount`, `assigned_associate`,
`loyalty_id`, `member_name`,
`member_phone`,
`loyalty_tier`, `member_verified_datetime`, `acquisition_channel`, `merchandise_sales_excluding_reward_items`, `service_fee`, `third_party_platform_discount`, `physical_card_sales_amount`, `order_associate`,
`gross_sales`, `discount_total`, `net_merchandise_sales`, `product_promotion_discount_total`, `order_promotion_discount`, `product_manual_discount`, `order_manual_discount`, `order_rounding_discount`,
`gift_discount`, `order_coupon_discount`, `product_coupon_discount`, `loyalty_discount`, `discount_variance`
from `hrs_us_data_sythetic`.`sales_by_order`
where `document_type` != 'Return' and `order_status` not in ('Return', 'Canceled')),

order_data as (
select `store_code`,`store_name`,`order_id`,`original_order_id`,`delivery_order_id`,`document_type`,`function_type`,`order_type`,`payment_status`,`order_status`,`sale_datetime`,`order_promotion`,`amount_due`,
`amount_paid`,`payment_method`,`sales_channel`,`channel_type`,`amount_paid_excluding_points_stored_value_and_vouchers`,
`physical_voucher_payment`,`points_payment`,`cost_amount`,`gross_profit`,`unpaid_amount`,`assigned_associate`,`loyalty_id`,`member_name`,`member_phone`,`loyalty_tier`,
COALESCE(NULLIF(TRIM(`loyalty_id`), ''), 'non-member') AS member_key,
`member_verified_datetime`,`acquisition_channel`,`merchandise_sales_excluding_reward_items`,
`service_fee`,`third_party_platform_discount`,`physical_card_sales_amount`,`order_associate`,`gross_sales`,`discount_total`,`net_merchandise_sales`,`product_promotion_discount_total`,`order_promotion_discount`,`product_manual_discount`,
`order_manual_discount`,`order_rounding_discount`,`gift_discount`,`order_coupon_discount`,`product_coupon_discount`,`loyalty_discount`,`discount_variance`
from t4
)
select d.*, a.`store_gross_profit` `detail_store_gross_profit`, a.`supply_chain_gross_profit` `detail_supply_chain_gross_profit`, a.`net_line_amount` `detail_net_merchandise_sales`
from order_data d
inner join aggregated a on d.`order_id` = a.`order_id`;

# step: Order join row-count audit
WITH
t1 AS (
    SELECT
        `store_name`,
        `order_id`
    FROM `hrs_us_data_sythetic`.`retail_sales_detail`
    WHERE `sale_type` != 'Return'
      AND `order_status` NOT IN ('Canceled', 'Return')
      AND NULLIF(TRIM(`department`), '') IS NOT NULL
      AND NULLIF(TRIM(`brand`), '') IS NOT NULL
      AND NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

aggregated AS (
    SELECT
        `store_name`,
        `order_id`
    FROM t1
    GROUP BY
        `store_name`,
        `order_id`
),

t4 AS (
    SELECT
        `order_id`
    FROM `hrs_us_data_sythetic`.`sales_by_order`
    WHERE `document_type` != 'Return'
      AND `order_status` NOT IN ('Return', 'Canceled')
),

summary AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM `hrs_us_data_sythetic`.`retail_sales_detail`
        ) AS detail_total_rows,

        (SELECT COUNT(*) FROM t1) AS detail_filtered_rows,

        (SELECT COUNT(*) FROM aggregated) AS detail_aggregated_rows,

        (
            SELECT COUNT(*)
            FROM `hrs_us_data_sythetic`.`sales_by_order`
        ) AS order_total_rows,

        (SELECT COUNT(*) FROM t4) AS order_filtered_rows,

        (
            SELECT COUNT(*)
            FROM t4 AS d
            INNER JOIN aggregated AS a
                ON d.`order_id` = a.`order_id`
        ) AS joined_rows
)

SELECT
    detail_total_rows      AS `detail_total_rows`,
    detail_filtered_rows   AS `detail_filtered_rows`,
    ROUND(
        100.0 * detail_filtered_rows / NULLIF(detail_total_rows, 0),
        2
    )                      AS `detail_retained_pct`,
    detail_aggregated_rows AS `detail_aggregated_rows`,

    order_total_rows       AS `order_total_rows`,
    order_filtered_rows    AS `order_filtered_rows`,
    ROUND(
        100.0 * order_filtered_rows / NULLIF(order_total_rows, 0),
        2
    )                      AS `order_retained_pct`,

    joined_rows            AS `joined_rows`,
    ROUND(
        100.0 * joined_rows / NULLIF(order_filtered_rows, 0),
        2
    ) AS `order_match_pct`
FROM summary;

# step: Product-level sales export
with t1 as (
select `store_type`,`store_code`,`store_name`,`order_id`,`sale_type`,`function_type`,`order_type`,
`sales_channel`,`channel_type`,
`payment_status`,`order_status`,
date_format(CAST(`sale_datetime` AS DATETIME), '%Y-%m-%d %H:%i') `sale_datetime`,
`sales_associate_id`,`sales_associate`,
`cashier_name`,`sales_rep`,`product_code`,`sku`,`product_name`,`product_line`,
TRIM(`brand`) `brand`,
`preferred_supplier`,`department`,`category`,`subcategory`,CAST(NULLIF(TRIM(`quantity`), '') AS DECIMAL(18, 4)) AS `quantity`,
`delivered_quantity`,`undelivered_quantity`,CAST(NULLIF(TRIM(`list_unit_price`), '') AS DECIMAL(18, 4)) AS `list_unit_price`,`sale_unit_price`,CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4)) AS `net_line_amount`,`catalog_unit_cost`,`supply_chain_unit_cost`,
`supply_chain_line_cost`,`supply_chain_gross_profit`,`store_unit_cost`,`store_line_cost`,`store_gross_profit`,`line_discount_type`,
`line_discount`,`coupon_discount`,`sales_including_coupon`,`is_gift`,
`line_notes`,`order_notes`,`loyalty_id`,`member_name`,`member_phone`,`assigned_associate`,`loyalty_tier`,
COALESCE(NULLIF(TRIM(`loyalty_id`), ''), 'non-member') AS member_key,
`order_promotion`,`product_promotion`
from `hrs_us_data_sythetic`.`retail_sales_detail`
where `sale_type` != 'Return' and `order_status` not in ('Canceled', 'Return')
and NULLIF(TRIM(`department`), '') IS NOT NULL and NULLIF(TRIM(`brand`), '') IS NOT NULL and NULLIF(TRIM(`product_name`), '') IS NOT NULL
),
t5 AS (
    SELECT `store_code`, `order_id`, `product_code`, `sku`, `product_name`,
           DATE_FORMAT(CAST(`sale_datetime` AS DATETIME), '%Y-%m-%d %H:%i') AS `sale_datetime`,
           `is_gift`, CAST(NULLIF(TRIM(`quantity`), '') AS DECIMAL(18, 4)) AS `quantity`, CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4)) AS `net_line_amount`, CAST(NULLIF(TRIM(`list_unit_price`), '') AS DECIMAL(18, 4)) AS `list_unit_price`, CAST(NULLIF(TRIM(`gross_sales`), '') AS DECIMAL(18, 4)) AS `gross_sales`, CAST(NULLIF(TRIM(`discount_total`), '') AS DECIMAL(18, 4)) AS `discount_total`
    FROM `hrs_us_data_sythetic`.`sales_by_product`
    WHERE `sale_type` <> 'Return'
      AND `order_status` NOT IN ('Canceled', 'Return')
      AND NULLIF(TRIM(`department`), '') IS NOT NULL AND NULLIF(TRIM(`brand`), '') IS NOT NULL AND NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

a_checked AS (
    SELECT
        t1.*,
        COUNT(*) OVER (
            PARTITION BY
                `store_code`,
                `order_id`,
                `product_code`,
                `sku`,
                `product_name`,
                `sale_datetime`,
                `is_gift`,
                `quantity`,
                `net_line_amount`,
                `list_unit_price`

        ) AS `retail_key_row_count`
    FROM t1
),

b_checked AS (
    SELECT
        t5.*,
        COUNT(*) OVER (
            PARTITION BY
                `store_code`,
                `order_id`,
                `product_code`,
                `sku`,
                `product_name`,
                `sale_datetime`,
                `is_gift`,
                `quantity`,
                `net_line_amount`,
                `list_unit_price`
        ) AS `standard_key_row_count`
    FROM t5
),

b_distinct_amounts AS (
    SELECT DISTINCT
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`,
        `standard_key_row_count`, `gross_sales`, `discount_total`
    FROM b_checked
),

b_lookup AS (
    SELECT
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`,
        MAX(`standard_key_row_count`) AS `standard_key_row_count`,
        COUNT(*) AS `standard_amount_pair_count`,
        MIN(`gross_sales`) AS `standard_gross_sales`,
        MIN(`discount_total`) AS `standard_discount_total`,
        MAX(CASE
            WHEN `gross_sales` IS NULL OR `discount_total` IS NULL
            THEN 1 ELSE 0
        END) AS `standard_amount_missing`,
        MAX(CASE
            WHEN ABS(ROUND(
                `gross_sales` - `discount_total` - `net_line_amount`, 4
            )) > 0.01
            THEN 1 ELSE 0
        END) AS `standard_amount_out_of_balance`
    FROM b_distinct_amounts
    GROUP BY
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`
),

c AS (
    SELECT
        a.*,
        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN b.`standard_gross_sales`
             ELSE NULL
        END AS `matched_gross_sales`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN b.`standard_discount_total`
             ELSE NULL
        END AS `matched_discount_total`,

        b.`standard_key_row_count`,
        b.`standard_amount_pair_count`,
        b.`standard_amount_missing`,
        b.`standard_amount_out_of_balance`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN 1 ELSE 0
        END AS `amounts_matched`,

        CASE
            WHEN a.`store_code` IS NULL OR a.`order_id` IS NULL
              OR a.`product_code` IS NULL OR a.`sku` IS NULL
              OR a.`product_name` IS NULL OR a.`sale_datetime` IS NULL
              OR a.`is_gift` IS NULL OR a.`quantity` IS NULL
              OR a.`net_line_amount` IS NULL OR a.`list_unit_price` IS NULL
                THEN 'missing_key'
            WHEN b.`standard_key_row_count` IS NULL
                THEN 'no_standard_row'
            WHEN a.`retail_key_row_count` <> b.`standard_key_row_count`
                THEN 'key_count_mismatch'
            WHEN b.`standard_amount_missing` = 1
                THEN 'missing_standard_amount'
            WHEN b.`standard_amount_pair_count` <> 1
                THEN 'conflicting_standard_amounts'
            WHEN b.`standard_amount_out_of_balance` = 1
                THEN 'standard_amount_out_of_balance'
            WHEN a.`retail_key_row_count` = 1
                THEN 'unique_match'
            ELSE 'matching_duplicate_group'
        END AS `match_status`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN ROUND(
                 b.`standard_gross_sales` - b.`standard_discount_total`
                 - a.`net_line_amount`, 4
             )
             ELSE NULL
        END AS `amount_reconciliation_difference`

    FROM a_checked a
    LEFT JOIN b_lookup b
        ON a.`store_code` = b.`store_code`
       AND a.`order_id` = b.`order_id`
       AND a.`product_code` = b.`product_code`
       AND a.`sku` = b.`sku`
       AND a.`product_name` = b.`product_name`
       AND a.`sale_datetime` = b.`sale_datetime`
       AND a.`is_gift` = b.`is_gift`
       AND a.`quantity` = b.`quantity`
       AND a.`net_line_amount` = b.`net_line_amount`
       AND a.`list_unit_price` = b.`list_unit_price`
)

SELECT *
FROM c
where `amounts_matched` = 1;

# step: Product join and match-status audit
with t1 as (
select `store_type`,`store_code`,`store_name`,`order_id`,`sale_type`,`function_type`,`order_type`,
`sales_channel`,`channel_type`,
`payment_status`,`order_status`,
date_format(CAST(`sale_datetime` AS DATETIME), '%Y-%m-%d %H:%i') `sale_datetime`,
`sales_associate_id`,`sales_associate`,
`cashier_name`,`sales_rep`,`product_code`,`sku`,`product_name`,`product_line`,
TRIM(`brand`) `brand`,
`preferred_supplier`,`department`,`category`,`subcategory`,CAST(NULLIF(TRIM(`quantity`), '') AS DECIMAL(18, 4)) AS `quantity`,
`delivered_quantity`,`undelivered_quantity`,CAST(NULLIF(TRIM(`list_unit_price`), '') AS DECIMAL(18, 4)) AS `list_unit_price`,`sale_unit_price`,CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4)) AS `net_line_amount`,`catalog_unit_cost`,`supply_chain_unit_cost`,
`supply_chain_line_cost`,`supply_chain_gross_profit`,`store_unit_cost`,`store_line_cost`,`store_gross_profit`,`line_discount_type`,
`line_discount`,`coupon_discount`,`sales_including_coupon`,`is_gift`,
`line_notes`,`order_notes`,`loyalty_id`,`member_name`,`member_phone`,`assigned_associate`,`loyalty_tier`,
COALESCE(NULLIF(TRIM(`loyalty_id`), ''), 'non-member') AS member_key,
`order_promotion`,`product_promotion`
from `hrs_us_data_sythetic`.`retail_sales_detail`
where `sale_type` != 'Return' and `order_status` not in ('Canceled', 'Return')
and NULLIF(TRIM(`department`), '') IS NOT NULL and NULLIF(TRIM(`brand`), '') IS NOT NULL and NULLIF(TRIM(`product_name`), '') IS NOT NULL
),
t5 AS (
    SELECT `store_code`, `order_id`, `product_code`, `sku`, `product_name`,
           DATE_FORMAT(CAST(`sale_datetime` AS DATETIME), '%Y-%m-%d %H:%i') AS `sale_datetime`,
           `is_gift`, CAST(NULLIF(TRIM(`quantity`), '') AS DECIMAL(18, 4)) AS `quantity`, CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4)) AS `net_line_amount`, CAST(NULLIF(TRIM(`list_unit_price`), '') AS DECIMAL(18, 4)) AS `list_unit_price`, CAST(NULLIF(TRIM(`gross_sales`), '') AS DECIMAL(18, 4)) AS `gross_sales`, CAST(NULLIF(TRIM(`discount_total`), '') AS DECIMAL(18, 4)) AS `discount_total`
    FROM `hrs_us_data_sythetic`.`sales_by_product`
    WHERE `sale_type` <> 'Return'
      AND `order_status` NOT IN ('Canceled', 'Return')
      AND NULLIF(TRIM(`department`), '') IS NOT NULL AND NULLIF(TRIM(`brand`), '') IS NOT NULL AND NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

a_checked AS (
    SELECT
        t1.*,
        COUNT(*) OVER (
            PARTITION BY
                `store_code`,
                `order_id`,
                `product_code`,
                `sku`,
                `product_name`,
                `sale_datetime`,
                `is_gift`,
                `quantity`,
                `net_line_amount`,
                `list_unit_price`

        ) AS `retail_key_row_count`
    FROM t1
),

b_checked AS (
    SELECT
        t5.*,
        COUNT(*) OVER (
            PARTITION BY
                `store_code`,
                `order_id`,
                `product_code`,
                `sku`,
                `product_name`,
                `sale_datetime`,
                `is_gift`,
                `quantity`,
                `net_line_amount`,
                `list_unit_price`
        ) AS `standard_key_row_count`
    FROM t5
),

b_distinct_amounts AS (
    SELECT DISTINCT
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`,
        `standard_key_row_count`, `gross_sales`, `discount_total`
    FROM b_checked
),

b_lookup AS (
    SELECT
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`,
        MAX(`standard_key_row_count`) AS `standard_key_row_count`,
        COUNT(*) AS `standard_amount_pair_count`,
        MIN(`gross_sales`) AS `standard_gross_sales`,
        MIN(`discount_total`) AS `standard_discount_total`,
        MAX(CASE
            WHEN `gross_sales` IS NULL OR `discount_total` IS NULL
            THEN 1 ELSE 0
        END) AS `standard_amount_missing`,
        MAX(CASE
            WHEN ABS(ROUND(
                `gross_sales` - `discount_total` - `net_line_amount`, 4
            )) > 0.01
            THEN 1 ELSE 0
        END) AS `standard_amount_out_of_balance`
    FROM b_distinct_amounts
    GROUP BY
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`
),

c AS (
    SELECT
        a.*,
        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN b.`standard_gross_sales`
             ELSE NULL
        END AS `matched_gross_sales`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN b.`standard_discount_total`
             ELSE NULL
        END AS `matched_discount_total`,

        b.`standard_key_row_count`,
        b.`standard_amount_pair_count`,
        b.`standard_amount_missing`,
        b.`standard_amount_out_of_balance`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN 1 ELSE 0
        END AS `amounts_matched`,

        CASE
            WHEN a.`store_code` IS NULL OR a.`order_id` IS NULL
              OR a.`product_code` IS NULL OR a.`sku` IS NULL
              OR a.`product_name` IS NULL OR a.`sale_datetime` IS NULL
              OR a.`is_gift` IS NULL OR a.`quantity` IS NULL
              OR a.`net_line_amount` IS NULL OR a.`list_unit_price` IS NULL
                THEN 'missing_key'
            WHEN b.`standard_key_row_count` IS NULL
                THEN 'no_standard_row'
            WHEN a.`retail_key_row_count` <> b.`standard_key_row_count`
                THEN 'key_count_mismatch'
            WHEN b.`standard_amount_missing` = 1
                THEN 'missing_standard_amount'
            WHEN b.`standard_amount_pair_count` <> 1
                THEN 'conflicting_standard_amounts'
            WHEN b.`standard_amount_out_of_balance` = 1
                THEN 'standard_amount_out_of_balance'
            WHEN a.`retail_key_row_count` = 1
                THEN 'unique_match'
            ELSE 'matching_duplicate_group'
        END AS `match_status`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN ROUND(
                 b.`standard_gross_sales` - b.`standard_discount_total`
                 - a.`net_line_amount`, 4
             )
             ELSE NULL
        END AS `amount_reconciliation_difference`

    FROM a_checked a
    LEFT JOIN b_lookup b
        ON a.`store_code` = b.`store_code`
       AND a.`order_id` = b.`order_id`
       AND a.`product_code` = b.`product_code`
       AND a.`sku` = b.`sku`
       AND a.`product_name` = b.`product_name`
       AND a.`sale_datetime` = b.`sale_datetime`
       AND a.`is_gift` = b.`is_gift`
       AND a.`quantity` = b.`quantity`
       AND a.`net_line_amount` = b.`net_line_amount`
       AND a.`list_unit_price` = b.`list_unit_price`
),
source_counts AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM `hrs_us_data_sythetic`.`retail_sales_detail`
        ) AS a_source_rows,
        (
            SELECT COUNT(*)
            FROM `hrs_us_data_sythetic`.`sales_by_product`
        ) AS b_source_rows
),

process_counts AS (
    SELECT
        (SELECT COUNT(*) FROM t1) AS t1_rows,
        (SELECT COUNT(*) FROM t5) AS t5_rows,
        (SELECT COUNT(*) FROM c) AS c_rows,
        (
            SELECT COUNT(*)
            FROM c
            WHERE `amounts_matched` = 1
        ) AS final_rows
),

match_status_counts AS (
    SELECT
        `match_status`,
        COUNT(*) AS status_rows
    FROM c
    GROUP BY `match_status`
),

report AS (
    SELECT
        1 AS sort_order,
        'Source filtering' AS `check_group`,
        'Retail sales detail' AS `check_name`,
        s.a_source_rows AS `baseline_rows`,
        p.t1_rows AS `result_rows`
    FROM source_counts s
    CROSS JOIN process_counts p

    UNION ALL

    SELECT
        2,
        'Source filtering',
        'Standard product sales',
        s.b_source_rows,
        p.t5_rows
    FROM source_counts s
    CROSS JOIN process_counts p

    UNION ALL

    SELECT
        3,
        'Final filtering',
        'Matched product sales detail',
        p.c_rows,
        p.final_rows
    FROM process_counts p

    UNION ALL

    SELECT
        4,
        'Match status distribution',
        m.`match_status`,
        p.c_rows,
        m.status_rows
    FROM match_status_counts m
    CROSS JOIN process_counts p
)

SELECT
    `check_group`,
    `check_name`,
    `baseline_rows`,
    `result_rows`,
    ROUND(
        100.0 * `result_rows` / NULLIF(`baseline_rows`, 0),
        2
    ) AS `result_pct`
FROM report
ORDER BY
    sort_order,
    `result_rows` DESC,
    `check_name`;

# step: Amount audit for the three source tables
WITH
standard_product AS (
    SELECT
        COUNT(*) AS filtered_rows,
        ROUND(SUM(CAST(NULLIF(TRIM(`gross_sales`), '') AS DECIMAL(18, 4))), 2) AS flow_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`discount_total`), '') AS DECIMAL(18, 4))), 2) AS discount_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4))), 2) AS product_actual_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`gross_profit`), '') AS DECIMAL(18, 4))), 2) AS gross_profit
    FROM `hrs_us_data_sythetic`.`sales_by_product`
    WHERE `sale_type` != 'Return'
      AND `order_status` NOT IN ('Canceled', 'Return')
      AND NULLIF(TRIM(`department`), '') IS NOT NULL
      AND NULLIF(TRIM(`brand`), '') IS NOT NULL
      AND NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

retail_detail AS (
    SELECT
        COUNT(*) AS filtered_rows,
        ROUND(SUM(CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4))), 2) AS actual_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`supply_chain_gross_profit`), '') AS DECIMAL(18, 4))), 2) AS supply_chain_profit,
        ROUND(SUM(CAST(NULLIF(TRIM(`store_gross_profit`), '') AS DECIMAL(18, 4))), 2) AS store_profit
    FROM `hrs_us_data_sythetic`.`retail_sales_detail`
    WHERE `sale_type` != 'Return'
      AND `order_status` NOT IN ('Canceled', 'Return')
      AND NULLIF(TRIM(`department`), '') IS NOT NULL
      AND NULLIF(TRIM(`brand`), '') IS NOT NULL
      AND NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

standard_order AS (
    SELECT
        COUNT(*) AS filtered_rows,
        ROUND(SUM(CAST(NULLIF(TRIM(`gross_sales`), '') AS DECIMAL(18, 4))), 2) AS flow_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`discount_total`), '') AS DECIMAL(18, 4))), 2) AS discount_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`net_merchandise_sales`), '') AS DECIMAL(18, 4))), 2) AS product_actual_amount,
        ROUND(SUM(CAST(NULLIF(TRIM(`gross_profit`), '') AS DECIMAL(18, 4))), 2) AS gross_profit
    FROM `hrs_us_data_sythetic`.`sales_by_order`
    WHERE `document_type` != 'Return'
      AND `order_status` NOT IN ('Return', 'Canceled')
)

SELECT
    'sales_by_product' AS `source_table`,
    filtered_rows AS `filtered_rows`,
    flow_amount AS `gross_sales_total`,
    discount_amount AS `discount_total`,
    product_actual_amount AS `standard_net_merchandise_sales_total`,
    gross_profit AS `gross_profit_total`,
    NULL AS `retail_net_merchandise_sales_total`,
    NULL AS `supply_chain_gross_profit_total`,
    NULL AS `store_gross_profit_total`
FROM standard_product

UNION ALL

SELECT
    'retail_sales_detail',
    filtered_rows,
    NULL,
    NULL,
    NULL,
    NULL,
    actual_amount,
    supply_chain_profit,
    store_profit
FROM retail_detail

UNION ALL

SELECT
    'sales_by_order',
    filtered_rows,
    flow_amount,
    discount_amount,
    product_actual_amount,
    gross_profit,
    NULL,
    NULL,
    NULL
FROM standard_order;

# step: Amount audit for the order-level export
with t1 as (
select `store_type`,`store_code`,`store_name`,`order_id`,`sale_type`,`function_type`,`order_type`,
`sales_channel`,`channel_type`,
`payment_status`,`order_status`,
CAST(`sale_datetime` AS DATETIME) `sale_datetime`,
`sales_associate_id`,`sales_associate`,
`cashier_name`,`sales_rep`,`product_code`,`sku`,`product_name`,`product_line`,`brand`,
`preferred_supplier`,`department`,`category`,`subcategory`,`quantity`,
`delivered_quantity`,`undelivered_quantity`,`list_unit_price`,`sale_unit_price`,`net_line_amount`,`catalog_unit_cost`,`supply_chain_unit_cost`,
`supply_chain_line_cost`,`supply_chain_gross_profit`,`store_unit_cost`,`store_line_cost`,`store_gross_profit`,`line_discount_type`,
`line_discount`,`coupon_discount`,`sales_including_coupon`,`is_gift`,
`line_notes`,`order_notes`,`loyalty_id`,`member_name`,`member_phone`,`assigned_associate`,`loyalty_tier`,
`order_promotion`,`product_promotion`
from `hrs_us_data_sythetic`.`retail_sales_detail`
where `sale_type` != 'Return' and `order_status` not in ('Canceled', 'Return')
and NULLIF(TRIM(`department`), '') IS NOT NULL and NULLIF(TRIM(`brand`), '') IS NOT NULL and NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

aggregated as (
select `store_name`, `order_id`, min(`sale_datetime`) `sale_datetime`,
group_concat(distinct `sale_type` separator '|') `sale_type`,
group_concat(distinct `function_type` separator '|') `function_type`,
group_concat(distinct `order_type` separator '|') `order_type`,
group_concat(distinct `payment_status` separator '|') `payment_status`,
group_concat(distinct `order_status` separator '|') `order_status`,
group_concat(distinct `sales_associate_id` separator '|') `sales_associate_id`,
group_concat(distinct `sales_associate` separator '|') `sales_associate`,
group_concat(distinct `cashier_name` separator '|') `cashier_name`,
group_concat(distinct `sales_rep` separator '|') `sales_rep`,
group_concat(distinct `product_name` separator '|') `product_name`,
group_concat(distinct `brand` separator '|') `brand`,
group_concat(distinct `preferred_supplier` separator '|') `preferred_supplier`,
group_concat(distinct `department` separator '|') `department`,
group_concat(distinct `category` separator '|') `category`,
group_concat(distinct `subcategory` separator '|') `subcategory`,

-- Exclude non-merchandise departments from item and department metrics.
sum(`quantity`) `total_quantity`,
(
sum(case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `delivered_quantity` else 0 end) +
sum(case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `undelivered_quantity` else 0 end)
) `order_item_quantity`,
count(distinct case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `department` end) `order_department_count`,
avg(case when `department` not in ('Marketing Materials', 'Service Fees', 'Entertainment', 'Gift Management', 'Temporary Franchise', 'Vouchers') then `list_unit_price`else 0 end) `average_list_unit_price`,
SUM(CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4))) `net_line_amount`,
SUM(CAST(NULLIF(TRIM(`supply_chain_line_cost`), '') AS DECIMAL(18, 4))) `supply_chain_line_cost`,
SUM(CAST(NULLIF(TRIM(`supply_chain_gross_profit`), '') AS DECIMAL(18, 4))) `supply_chain_gross_profit`,
SUM(CAST(NULLIF(TRIM(`store_line_cost`), '') AS DECIMAL(18, 4))) `store_line_cost`,
SUM(CAST(NULLIF(TRIM(`store_gross_profit`), '') AS DECIMAL(18, 4))) `store_gross_profit`,
group_concat(distinct `line_discount_type` separator '|') `order_line_discount_types`,
SUM(CAST(NULLIF(TRIM(`line_discount`), '') AS DECIMAL(18, 4))) `line_discount`,
SUM(CAST(NULLIF(TRIM(`coupon_discount`), '') AS DECIMAL(18, 4))) `coupon_discount`,
SUM(CAST(NULLIF(TRIM(`sales_including_coupon`), '') AS DECIMAL(18, 4))) `sales_including_coupon`,
if(sum(case when `is_gift` = 'Yes' then 1 else 0 end) >0, 'Has Gift', 'No Gift') `order_has_gift`,
group_concat(distinct `order_promotion` separator '|') `order_promotion`,
group_concat(distinct `product_promotion` separator '|') `product_promotion`
from t1
group by `store_name`, `order_id`
),
t4 as (
select `store_code`, `store_name`, `order_id`, `original_order_id`, `delivery_order_id`, `document_type`, `function_type`, `order_type`, `payment_status`, `order_status`,
CAST(`sale_datetime` AS DATETIME) `sale_datetime`,
`order_promotion`, `amount_due`, `amount_paid`, `payment_method`,
`sales_channel`,`channel_type`,
`amount_paid_excluding_points_stored_value_and_vouchers`, `physical_voucher_payment`, `points_payment`, `cost_amount`, `gross_profit`, `unpaid_amount`, `assigned_associate`,
`loyalty_id`, `member_name`,
`member_phone`,
`loyalty_tier`, `member_verified_datetime`, `acquisition_channel`, `merchandise_sales_excluding_reward_items`, `service_fee`, `third_party_platform_discount`, `physical_card_sales_amount`, `order_associate`,
`gross_sales`, `discount_total`, `net_merchandise_sales`, `product_promotion_discount_total`, `order_promotion_discount`, `product_manual_discount`, `order_manual_discount`, `order_rounding_discount`,
`gift_discount`, `order_coupon_discount`, `product_coupon_discount`, `loyalty_discount`, `discount_variance`
from `hrs_us_data_sythetic`.`sales_by_order`
where `document_type` != 'Return' and `order_status` not in ('Return', 'Canceled')),

order_data as (
select `store_code`,`store_name`,`order_id`,`original_order_id`,`delivery_order_id`,`document_type`,`function_type`,`order_type`,`payment_status`,`order_status`,`sale_datetime`,`order_promotion`,`amount_due`,
`amount_paid`,`payment_method`,`sales_channel`,`channel_type`,`amount_paid_excluding_points_stored_value_and_vouchers`,
`physical_voucher_payment`,`points_payment`,`cost_amount`,`gross_profit`,`unpaid_amount`,`assigned_associate`,`loyalty_id`,`member_name`,`member_phone`,`loyalty_tier`,
COALESCE(NULLIF(TRIM(`loyalty_id`), ''), 'non-member') AS member_key,
`member_verified_datetime`,`acquisition_channel`,`merchandise_sales_excluding_reward_items`,
`service_fee`,`third_party_platform_discount`,`physical_card_sales_amount`,`order_associate`,`gross_sales`,`discount_total`,`net_merchandise_sales`,`product_promotion_discount_total`,`order_promotion_discount`,`product_manual_discount`,
`order_manual_discount`,`order_rounding_discount`,`gift_discount`,`order_coupon_discount`,`product_coupon_discount`,`loyalty_discount`,`discount_variance`
from t4
)
SELECT
    COUNT(*) AS `joined_rows`,

    ROUND(SUM(CAST(NULLIF(TRIM(d.`gross_sales`), '') AS DECIMAL(18, 4))), 2) AS `gross_sales_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(d.`discount_total`), '') AS DECIMAL(18, 4))), 2) AS `discount_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(d.`net_merchandise_sales`), '') AS DECIMAL(18, 4))), 2) AS `standard_net_merchandise_sales_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(d.`gross_profit`), '') AS DECIMAL(18, 4))), 2) AS `gross_profit_total`,

    ROUND(SUM(CAST(NULLIF(TRIM(a.`net_line_amount`), '') AS DECIMAL(18, 4))), 2) AS `detail_net_merchandise_sales_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(a.`supply_chain_gross_profit`), '') AS DECIMAL(18, 4))), 2) AS `detail_supply_chain_gross_profit_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(a.`store_gross_profit`), '') AS DECIMAL(18, 4))), 2) AS `detail_store_gross_profit_total`
from order_data d
inner join aggregated a on d.`order_id` = a.`order_id`;

# step: Amount audit for the product-level export
with t1 as (
select `store_type`,`store_code`,`store_name`,`order_id`,`sale_type`,`function_type`,`order_type`,
`sales_channel`,`channel_type`,
`payment_status`,`order_status`,
date_format(CAST(`sale_datetime` AS DATETIME), '%Y-%m-%d %H:%i') `sale_datetime`,
`sales_associate_id`,`sales_associate`,
`cashier_name`,`sales_rep`,`product_code`,`sku`,`product_name`,`product_line`,
TRIM(`brand`) `brand`,
`preferred_supplier`,`department`,`category`,`subcategory`,CAST(NULLIF(TRIM(`quantity`), '') AS DECIMAL(18, 4)) AS `quantity`,
`delivered_quantity`,`undelivered_quantity`,CAST(NULLIF(TRIM(`list_unit_price`), '') AS DECIMAL(18, 4)) AS `list_unit_price`,`sale_unit_price`,CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4)) AS `net_line_amount`,`catalog_unit_cost`,`supply_chain_unit_cost`,
`supply_chain_line_cost`,`supply_chain_gross_profit`,`store_unit_cost`,`store_line_cost`,`store_gross_profit`,`line_discount_type`,
`line_discount`,`coupon_discount`,`sales_including_coupon`,`is_gift`,
`line_notes`,`order_notes`,`loyalty_id`,`member_name`,`member_phone`,`assigned_associate`,`loyalty_tier`,
COALESCE(NULLIF(TRIM(`loyalty_id`), ''), 'non-member') AS member_key,
`order_promotion`,`product_promotion`
from `hrs_us_data_sythetic`.`retail_sales_detail`
where `sale_type` != 'Return' and `order_status` not in ('Canceled', 'Return')
and NULLIF(TRIM(`department`), '') IS NOT NULL and NULLIF(TRIM(`brand`), '') IS NOT NULL and NULLIF(TRIM(`product_name`), '') IS NOT NULL
),
t5 AS (
    SELECT `store_code`, `order_id`, `product_code`, `sku`, `product_name`,
           DATE_FORMAT(CAST(`sale_datetime` AS DATETIME), '%Y-%m-%d %H:%i') AS `sale_datetime`,
           `is_gift`, CAST(NULLIF(TRIM(`quantity`), '') AS DECIMAL(18, 4)) AS `quantity`, CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4)) AS `net_line_amount`, CAST(NULLIF(TRIM(`list_unit_price`), '') AS DECIMAL(18, 4)) AS `list_unit_price`, CAST(NULLIF(TRIM(`gross_sales`), '') AS DECIMAL(18, 4)) AS `gross_sales`, CAST(NULLIF(TRIM(`discount_total`), '') AS DECIMAL(18, 4)) AS `discount_total`
    FROM `hrs_us_data_sythetic`.`sales_by_product`
    WHERE `sale_type` <> 'Return'
      AND `order_status` NOT IN ('Canceled', 'Return')
      AND NULLIF(TRIM(`department`), '') IS NOT NULL AND NULLIF(TRIM(`brand`), '') IS NOT NULL AND NULLIF(TRIM(`product_name`), '') IS NOT NULL
),

a_checked AS (
    SELECT
        t1.*,
        COUNT(*) OVER (
            PARTITION BY
                `store_code`,
                `order_id`,
                `product_code`,
                `sku`,
                `product_name`,
                `sale_datetime`,
                `is_gift`,
                `quantity`,
                `net_line_amount`,
                `list_unit_price`

        ) AS `retail_key_row_count`
    FROM t1
),

b_checked AS (
    SELECT
        t5.*,
        COUNT(*) OVER (
            PARTITION BY
                `store_code`,
                `order_id`,
                `product_code`,
                `sku`,
                `product_name`,
                `sale_datetime`,
                `is_gift`,
                `quantity`,
                `net_line_amount`,
                `list_unit_price`
        ) AS `standard_key_row_count`
    FROM t5
),

b_distinct_amounts AS (
    SELECT DISTINCT
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`,
        `standard_key_row_count`, `gross_sales`, `discount_total`
    FROM b_checked
),

b_lookup AS (
    SELECT
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`,
        MAX(`standard_key_row_count`) AS `standard_key_row_count`,
        COUNT(*) AS `standard_amount_pair_count`,
        MIN(`gross_sales`) AS `standard_gross_sales`,
        MIN(`discount_total`) AS `standard_discount_total`,
        MAX(CASE
            WHEN `gross_sales` IS NULL OR `discount_total` IS NULL
            THEN 1 ELSE 0
        END) AS `standard_amount_missing`,
        MAX(CASE
            WHEN ABS(ROUND(
                `gross_sales` - `discount_total` - `net_line_amount`, 4
            )) > 0.01
            THEN 1 ELSE 0
        END) AS `standard_amount_out_of_balance`
    FROM b_distinct_amounts
    GROUP BY
        `store_code`, `order_id`, `product_code`, `sku`,
        `product_name`, `sale_datetime`, `is_gift`, `quantity`,
        `net_line_amount`, `list_unit_price`
),

c AS (
    SELECT
        a.*,
        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN b.`standard_gross_sales`
             ELSE NULL
        END AS `matched_gross_sales`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN b.`standard_discount_total`
             ELSE NULL
        END AS `matched_discount_total`,

        b.`standard_key_row_count`,
        b.`standard_amount_pair_count`,
        b.`standard_amount_missing`,
        b.`standard_amount_out_of_balance`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN 1 ELSE 0
        END AS `amounts_matched`,

        CASE
            WHEN a.`store_code` IS NULL OR a.`order_id` IS NULL
              OR a.`product_code` IS NULL OR a.`sku` IS NULL
              OR a.`product_name` IS NULL OR a.`sale_datetime` IS NULL
              OR a.`is_gift` IS NULL OR a.`quantity` IS NULL
              OR a.`net_line_amount` IS NULL OR a.`list_unit_price` IS NULL
                THEN 'missing_key'
            WHEN b.`standard_key_row_count` IS NULL
                THEN 'no_standard_row'
            WHEN a.`retail_key_row_count` <> b.`standard_key_row_count`
                THEN 'key_count_mismatch'
            WHEN b.`standard_amount_missing` = 1
                THEN 'missing_standard_amount'
            WHEN b.`standard_amount_pair_count` <> 1
                THEN 'conflicting_standard_amounts'
            WHEN b.`standard_amount_out_of_balance` = 1
                THEN 'standard_amount_out_of_balance'
            WHEN a.`retail_key_row_count` = 1
                THEN 'unique_match'
            ELSE 'matching_duplicate_group'
        END AS `match_status`,

        CASE WHEN a.`retail_key_row_count` = b.`standard_key_row_count`
                   AND b.`standard_amount_pair_count` = 1
                   AND b.`standard_amount_missing` = 0
                   AND b.`standard_amount_out_of_balance` = 0
             THEN ROUND(
                 b.`standard_gross_sales` - b.`standard_discount_total`
                 - a.`net_line_amount`, 4
             )
             ELSE NULL
        END AS `amount_reconciliation_difference`

    FROM a_checked a
    LEFT JOIN b_lookup b
        ON a.`store_code` = b.`store_code`
       AND a.`order_id` = b.`order_id`
       AND a.`product_code` = b.`product_code`
       AND a.`sku` = b.`sku`
       AND a.`product_name` = b.`product_name`
       AND a.`sale_datetime` = b.`sale_datetime`
       AND a.`is_gift` = b.`is_gift`
       AND a.`quantity` = b.`quantity`
       AND a.`net_line_amount` = b.`net_line_amount`
       AND a.`list_unit_price` = b.`list_unit_price`
)
SELECT
    COUNT(*) AS `matched_rows`,

    ROUND(SUM(CAST(NULLIF(TRIM(`matched_gross_sales`), '') AS DECIMAL(18, 4))), 2) AS `matched_gross_sales_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(`matched_discount_total`), '') AS DECIMAL(18, 4))), 2) AS `matched_discount_total`,

    ROUND(SUM(CAST(NULLIF(TRIM(`net_line_amount`), '') AS DECIMAL(18, 4))), 2) AS `detail_net_merchandise_sales_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(`supply_chain_gross_profit`), '') AS DECIMAL(18, 4))), 2) AS `detail_supply_chain_gross_profit_total`,
    ROUND(SUM(CAST(NULLIF(TRIM(`store_gross_profit`), '') AS DECIMAL(18, 4))), 2) AS `detail_store_gross_profit_total`

FROM c
WHERE `amounts_matched` = 1;

# step: Rebuild inventory balance intervals
-- DROP TABLE IF EXISTS `hrs_us_data_sythetic`.`stock_balance_intervals`;

CREATE TABLE `hrs_us_data_sythetic`.`stock_balance_intervals` AS
WITH params AS (
    SELECT CAST('2026-01-01' AS DATE) AS start_date,
           CAST('2026-11-30' AS DATE) AS end_date
),
eligible_movements AS (
    SELECT store_code, store_name, product_code, product_name,
           CAST(movement_datetime AS DATETIME) AS movement_time,
           CAST(NULLIF(TRIM(balance_after), '') AS DECIMAL(18, 4)) AS stock_after,
           CAST(NULLIF(TRIM(inbound_quantity), '') AS DECIMAL(18, 4)) AS qty_in,
           CAST(NULLIF(TRIM(outbound_quantity), '') AS DECIMAL(18, 4)) AS qty_out
    FROM `hrs_us_data_sythetic`.`inventory_movements`
    WHERE status = 'Completed'
),
balance_at_time AS (
    -- Conflicting or missing balances at the same timestamp remain unknown.
    SELECT store_code, product_code, movement_time,
           MAX(store_name) AS store_name,
           MAX(product_name) AS product_name,
           CASE
               WHEN COUNT(stock_after) = COUNT(*) AND MIN(stock_after) = MAX(stock_after)
               THEN MAX(stock_after)
           END AS stock_after,
           CASE
               WHEN COUNT(stock_after - qty_in + qty_out) = COUNT(*)
                AND MIN(stock_after - qty_in + qty_out) = MAX(stock_after - qty_in + qty_out)
               THEN MAX(stock_after - qty_in + qty_out)
           END AS stock_before
    FROM eligible_movements
    CROSS JOIN params
    WHERE movement_time >= start_date
      AND movement_time < DATE_ADD(end_date, INTERVAL 1 DAY)
    GROUP BY store_code, product_code, movement_time
),
ranked_balances AS (
    SELECT store_code, product_code, DATE(movement_time) AS stock_date,
           stock_after, stock_before,
           FIRST_VALUE(store_name) OVER latest_name AS store_name,
           FIRST_VALUE(product_name) OVER latest_name AS product_name,
           ROW_NUMBER() OVER (
               PARTITION BY store_code, product_code ORDER BY movement_time
           ) AS first_movement,
           ROW_NUMBER() OVER (
               PARTITION BY store_code, product_code, DATE(movement_time)
               ORDER BY movement_time DESC
           ) AS last_of_day
    FROM balance_at_time
    WINDOW latest_name AS (
        PARTITION BY store_code, product_code ORDER BY movement_time DESC
    )
),
balance_points AS (
    SELECT store_code, product_code, store_name, product_name,
           stock_date, stock_after AS balance
    FROM ranked_balances
    WHERE last_of_day = 1

    UNION ALL

    SELECT store_code, product_code, store_name, product_name,
           start_date AS stock_date, stock_before AS balance
    FROM ranked_balances
    CROSS JOIN params
    WHERE first_movement = 1 AND stock_date > start_date
),
code_changes AS (
    SELECT store_name, product_name, stock_date,
           COALESCE(balance, 0)
             - LAG(COALESCE(balance, 0), 1, 0) OVER code_history AS qty_change,
           CASE WHEN balance IS NULL THEN 1 ELSE 0 END
             - LAG(CASE WHEN balance IS NULL THEN 1 ELSE 0 END, 1, 0)
                 OVER code_history AS unknown_change
    FROM balance_points
    WINDOW code_history AS (
        PARTITION BY store_code, product_code ORDER BY stock_date
    )
),
name_daily_changes AS (
    SELECT store_name, product_name, stock_date,
           SUM(qty_change) AS qty_change,
           SUM(unknown_change) AS unknown_change
    FROM code_changes
    GROUP BY store_name, product_name, stock_date
),
name_balance_periods AS (
    SELECT store_name, product_name, stock_date,
           LEAD(stock_date) OVER name_history AS next_stock_date,
           SUM(qty_change) OVER name_history AS known_stock_qty,
           SUM(unknown_change) OVER name_history AS unknown_count
    FROM name_daily_changes
    WINDOW name_history AS (
        PARTITION BY store_name, product_name ORDER BY stock_date
    )
)
SELECT p.store_name AS store_name,
       p.product_name AS product_name,
       p.stock_date AS interval_start,
       COALESCE(
           DATE_SUB(p.next_stock_date, INTERVAL 1 DAY),
           d.end_date
       ) AS interval_end,
       CASE WHEN p.unknown_count = 0
            THEN p.known_stock_qty
       END AS ending_quantity,
       p.unknown_count AS ambiguous_product_code_count
FROM name_balance_periods AS p
CROSS JOIN params AS d;

# step: Daily ending inventory 2026-01-01 to 2026-03-31
WITH RECURSIVE calendar AS (
    SELECT CAST('2026-01-01' AS DATE) AS stock_date

    UNION ALL

    SELECT DATE_ADD(stock_date, INTERVAL 1 DAY)
    FROM calendar
    WHERE stock_date < CAST('2026-03-31' AS DATE)
)
SELECT c.stock_date AS `date`,
       i.store_name,
       i.product_name,
       i.ending_quantity,
       i.ambiguous_product_code_count
FROM calendar AS c
JOIN `hrs_us_data_sythetic`.`stock_balance_intervals` AS i
    ON c.stock_date BETWEEN i.interval_start AND i.interval_end
ORDER BY c.stock_date, i.store_name, i.product_name;

# step: Daily ending inventory 2026-04-01 to 2026-06-30
WITH RECURSIVE calendar AS (
    SELECT CAST('2026-04-01' AS DATE) AS stock_date

    UNION ALL

    SELECT DATE_ADD(stock_date, INTERVAL 1 DAY)
    FROM calendar
    WHERE stock_date < CAST('2026-06-30' AS DATE)
)
SELECT c.stock_date AS `date`,
       i.store_name,
       i.product_name,
       i.ending_quantity,
       i.ambiguous_product_code_count
FROM calendar AS c
JOIN `hrs_us_data_sythetic`.`stock_balance_intervals` AS i
    ON c.stock_date BETWEEN i.interval_start AND i.interval_end
ORDER BY c.stock_date, i.store_name, i.product_name;

# step: Daily ending inventory 2026-07-01 to 2026-09-30
WITH RECURSIVE calendar AS (
    SELECT CAST('2026-07-01' AS DATE) AS stock_date

    UNION ALL

    SELECT DATE_ADD(stock_date, INTERVAL 1 DAY)
    FROM calendar
    WHERE stock_date < CAST('2026-09-30' AS DATE)
)
SELECT c.stock_date AS `date`,
       i.store_name,
       i.product_name,
       i.ending_quantity,
       i.ambiguous_product_code_count
FROM calendar AS c
JOIN `hrs_us_data_sythetic`.`stock_balance_intervals` AS i
    ON c.stock_date BETWEEN i.interval_start AND i.interval_end
ORDER BY c.stock_date, i.store_name, i.product_name;

# step: Daily ending inventory 2026-10-01 to 2026-11-30
WITH RECURSIVE calendar AS (
    SELECT CAST('2026-10-01' AS DATE) AS stock_date

    UNION ALL

    SELECT DATE_ADD(stock_date, INTERVAL 1 DAY)
    FROM calendar
    WHERE stock_date < CAST('2026-11-30' AS DATE)
)
SELECT c.stock_date AS `date`,
       i.store_name,
       i.product_name,
       i.ending_quantity,
       i.ambiguous_product_code_count
FROM calendar AS c
JOIN `hrs_us_data_sythetic`.`stock_balance_intervals` AS i
    ON c.stock_date BETWEEN i.interval_start AND i.interval_end
ORDER BY c.stock_date, i.store_name, i.product_name;
