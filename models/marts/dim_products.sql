-- ---------------------------------------------------------------------------
-- KATMAN 3: MARTS - Boyut tablosu: Ürün
--
-- Ürün bazında satış performansını da ekliyoruz (satılan adet, ciro).
-- ---------------------------------------------------------------------------
with products as (

    select * from {{ ref('stg_products') }}

),

order_items as (

    select * from {{ ref('int_order_items_enriched') }}

),

product_sales as (

    select
        product_id,
        sum(quantity)                                          as units_sold,
        sum(case when is_completed then net_amount else 0 end) as product_revenue,
        count(distinct order_id)                               as order_count

    from order_items
    group by product_id

),

final as (

    select
        p.product_id,
        p.product_name,
        p.category,
        p.unit_price,
        p.is_active,
        p.created_at,

        coalesce(ps.units_sold, 0)       as units_sold,
        coalesce(ps.product_revenue, 0)  as product_revenue,
        coalesce(ps.order_count, 0)      as order_count

    from products as p
    left join product_sales as ps on p.product_id = ps.product_id

)

select * from final
