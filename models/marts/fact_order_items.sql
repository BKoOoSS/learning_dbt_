-- ---------------------------------------------------------------------------
-- KATMAN 3: MARTS - Fact tablosu: Sipariş satırları
--
-- En granüler fact tablosu. Ürün ve müşteri boyutlarıyla birleşik.
-- Analistler "hangi kategori ne kadar sattı" sorusunu bu tablodan yanıtlar.
-- ---------------------------------------------------------------------------
with order_items as (

    select * from {{ ref('int_order_items_enriched') }}

),

customers as (

    select * from {{ ref('dim_customers') }}

),

final as (

    select
        oi.order_item_id,
        oi.order_id,
        oi.product_id,
        oi.product_name,
        oi.category,

        oi.customer_id,
        c.full_name as customer_name,
        c.country   as customer_country,

        oi.order_date,
        oi.order_month,
        oi.order_year,
        oi.status,
        oi.is_completed,

        oi.quantity,
        oi.unit_price,
        oi.discount_rate,
        round(oi.gross_amount, 2) as gross_amount,
        round(oi.net_amount, 2)   as net_amount,
        round(case when oi.is_completed then oi.net_amount else 0 end, 2) as revenue_amount

    from order_items as oi
    left join customers as c on oi.customer_id = c.customer_id

)

select * from final
