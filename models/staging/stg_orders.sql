-- ---------------------------------------------------------------------------
-- KATMAN 1: STAGING - Sipariş başlıkları
-- ---------------------------------------------------------------------------
with source as (

    select * from {{ source('raw', 'raw_orders') }}

),

renamed as (

    select
        order_id,
        customer_id,
        cast(order_date as date)        as order_date,
        lower(trim(status))             as status,
        lower(trim(payment_method))     as payment_method,
        shipping_city,

        -- Tarihten türetilen kolonlar: üst katmanda tekrar tekrar
        -- date_trunc yazmamak için burada bir kez hesaplıyoruz.
        cast(date_trunc('month', order_date) as date) as order_month,
        cast(date_trunc('year', order_date) as date)  as order_year,

        -- İş kuralı: sadece bu statüdeki siparişler ciroya sayılır.
        case
            when lower(trim(status)) = 'completed' then true
            else false
        end as is_completed

    from source

)

select * from renamed
