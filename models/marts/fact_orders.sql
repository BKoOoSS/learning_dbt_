-- ---------------------------------------------------------------------------
-- KATMAN 3: MARTS - Fact tablosu: Siparişler
--
-- Star schema'daki "fact" tablosu: ölçülebilir sayılar (tutar, adet) +
-- boyut tablolarına foreign key.
-- ---------------------------------------------------------------------------
with orders as (

    select * from {{ ref('int_orders_aggregated') }}

),

customers as (

    select * from {{ ref('dim_customers') }}

),

final as (

    select
        o.order_id,
        o.customer_id,
        c.full_name            as customer_name,
        c.country              as customer_country,
        c.customer_segment,

        o.order_date,
        o.order_month,
        o.order_year,
        o.status,
        o.shipping_city,

        o.line_count,
        o.item_count,
        round(o.gross_amount, 2)   as gross_amount,
        round(o.net_amount, 2)     as net_amount,
        round(o.revenue_amount, 2) as revenue_amount

    from orders as o
    left join customers as c on o.customer_id = c.customer_id

)

select * from final
