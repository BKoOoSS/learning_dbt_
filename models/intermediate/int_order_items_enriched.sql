-- ---------------------------------------------------------------------------
-- KATMAN 2: INTERMEDIATE (ara katman)
--
-- Burada tekrar kullanılan iş mantığı bir araya getirilir.
-- Amaç: marts katmanındaki modellerin "okunabilir" kalması.
-- Materyalizasyon: view.
-- ---------------------------------------------------------------------------
with orders as (

    select * from {{ ref('stg_orders') }}

),

order_items as (

    select * from {{ ref('stg_order_items') }}

),

products as (

    select * from {{ ref('stg_products') }}

),

joined as (

    select
        oi.order_item_id,
        oi.order_id,
        o.order_date,
        o.order_month,
        o.order_year,
        o.status,
        o.is_completed,
        o.customer_id,
        o.shipping_city,

        oi.product_id,
        p.product_name,
        p.category,

        oi.quantity,
        oi.unit_price,
        oi.discount_rate,
        oi.gross_amount,
        oi.net_amount

    from order_items as oi
    inner join orders   as o  on oi.order_id   = o.order_id
    left  join products as p  on oi.product_id = p.product_id

)

select * from joined
