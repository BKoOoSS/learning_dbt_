-- ---------------------------------------------------------------------------
-- SINGULAR TEST: Sipariş satırı toplamı, sipariş başlığı ile tutarlı mı?
--
-- Kural: int_orders_aggregated.net_amount = o siparişin satırlarının toplamı
--        Bu test, join sırasında satır çoğalması (fan-out) olmadığını kanıtlar.
-- ---------------------------------------------------------------------------
with order_level as (

    select
        order_id,
        net_amount
    from {{ ref('int_orders_aggregated') }}

),

line_level as (

    select
        order_id,
        sum(net_amount) as line_net_amount
    from {{ ref('int_order_items_enriched') }}
    group by order_id

),

diff as (

    select
        o.order_id,
        o.net_amount        as order_net_amount,
        l.line_net_amount,
        o.net_amount - l.line_net_amount as difference
    from order_level as o
    inner join line_level as l on o.order_id = l.order_id
    where abs(o.net_amount - l.line_net_amount) > 0.01

)

select * from diff
