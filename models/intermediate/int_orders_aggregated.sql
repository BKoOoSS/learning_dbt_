-- ---------------------------------------------------------------------------
-- KATMAN 2: INTERMEDIATE - Sipariş düzeyinde özet
--
-- Bir siparişin tüm satırlarını tek satıra indirger.
-- Ciroya sadece "completed" siparişleri dahil ediyoruz, ama
-- farkı görebilmen için toplam tutar ve iptal tutarı ayrı kolonlarda.
-- ---------------------------------------------------------------------------
with order_items as (

    select * from {{ ref('int_order_items_enriched') }}

),

aggregated as (

    select
        order_id,
        max(order_date)     as order_date,
        max(order_month)    as order_month,
        max(order_year)     as order_year,
        max(status)         as status,
        max(is_completed)   as is_completed,
        max(customer_id)    as customer_id,
        max(shipping_city)  as shipping_city,

        count(distinct order_item_id)                    as line_count,
        sum(quantity)                                     as item_count,
        sum(gross_amount)                                 as gross_amount,
        sum(net_amount)                                   as net_amount,

        -- Ciroya sayılan tutar: completed değilse 0
        sum(case when is_completed then net_amount else 0 end) as revenue_amount

    from order_items
    group by order_id

)

select * from aggregated
