-- ---------------------------------------------------------------------------
-- KATMAN 1: STAGING - Sipariş satırları
--
-- Burada net ciro hesabı yapılır: adet * birim fiyat * (1 - indirim)
-- Yuvarlama yapılmaz; yuvarlama marts katmanının işi.
-- ---------------------------------------------------------------------------
with source as (

    select * from {{ source('raw', 'raw_order_items') }}

),

renamed as (

    select
        order_item_id,
        order_id,
        product_id,
        cast(quantity as integer)          as quantity,
        cast(unit_price as decimal(18, 2)) as unit_price,
        cast(discount_rate as decimal(5, 4)) as discount_rate,

        -- Brüt tutar (indirim öncesi)
        cast(quantity as integer) * cast(unit_price as decimal(18, 2)) as gross_amount,

        -- Net tutar (indirim sonrası) - KDV hariç
        cast(quantity as integer)
            * cast(unit_price as decimal(18, 2))
            * (1 - cast(discount_rate as decimal(5, 4)))               as net_amount

    from source

)

select * from renamed
