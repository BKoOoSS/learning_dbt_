-- ---------------------------------------------------------------------------
-- KATMAN 1: STAGING - Ürünler
-- ---------------------------------------------------------------------------
with source as (

    select * from {{ source('raw', 'raw_products') }}

),

renamed as (

    select
        product_id,
        trim(product_name)                 as product_name,
        trim(category)                     as category,
        cast(unit_price as decimal(18, 2)) as unit_price,
        cast(is_active as boolean)         as is_active,
        cast(created_at as date)           as created_at

    from source

)

select * from renamed
