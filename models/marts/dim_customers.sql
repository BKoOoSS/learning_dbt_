-- ---------------------------------------------------------------------------
-- KATMAN 3: MARTS (sunum katmanı) - Boyut tablosu: Müşteri
--
-- Bu tablolar BI araçlarının (Power BI, Metabase, Looker...) doğrudan
-- okuduğu tablolardır. Kolon isimleri iş diline yakın olmalı.
-- Materyalizasyon: table (her run'da yeniden oluşturulur, hızlı okunur).
-- ---------------------------------------------------------------------------
with customers as (

    select * from {{ ref('stg_customers') }}

),

orders as (

    select * from {{ ref('int_orders_aggregated') }}

),

customer_orders as (

    select
        customer_id,

        count(*)                                              as total_orders,
        count(case when is_completed then 1 end)              as completed_orders,
        count(case when not is_completed then 1 end)          as non_completed_orders,

        min(order_date)                                       as first_order_date,
        max(order_date)                                       as last_order_date,

        sum(revenue_amount)                                   as lifetime_revenue,
        round(avg(case when is_completed then revenue_amount end), 2) as avg_order_value

    from orders
    group by customer_id

),

final as (

    select
        c.customer_id,
        c.full_name,
        c.email,
        c.country,
        c.city,
        c.signup_date,
        c.is_active,

        coalesce(co.total_orders, 0)          as total_orders,
        coalesce(co.completed_orders, 0)      as completed_orders,
        coalesce(co.non_completed_orders, 0)  as non_completed_orders,
        co.first_order_date,
        co.last_order_date,
        coalesce(co.lifetime_revenue, 0)      as lifetime_revenue,
        co.avg_order_value,

        case
            when coalesce(co.lifetime_revenue, 0) >= 10000 then 'VIP'
            when coalesce(co.lifetime_revenue, 0) >= 3000  then 'Sadık'
            when coalesce(co.lifetime_revenue, 0) > 0      then 'Yeni'
            else 'Sipariş Yok'
        end as customer_segment

    from customers as c
    left join customer_orders as co on c.customer_id = co.customer_id

)

select * from final
