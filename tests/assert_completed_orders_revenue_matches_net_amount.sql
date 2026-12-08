-- ---------------------------------------------------------------------------
-- SINGULAR TEST (tek dosyalık, sadece SQL)
--
-- schema.yml'deki testler "generic" testlerdir, her modele tek satırla eklenir.
-- Singular test ise kendi yazdığın, projeye özel iş kuralıdır.
--
-- Kural: Her "completed" siparişin cirosu, o siparişin net tutarına eşit olmalı.
--        (Yani ciro hesabında satır kaybı / çift sayma olmasın.)
--
-- Mantık: dbt bu sorguyu çalıştırır. Dönen satır varsa test BAŞARISIZ olur.
-- ---------------------------------------------------------------------------
with orders as (

    select * from {{ ref('int_orders_aggregated') }}

),

revenue_mismatch as (

    select
        order_id,
        net_amount,
        revenue_amount,
        net_amount - revenue_amount as difference
    from orders
    where is_completed
      and round(net_amount, 2) <> round(revenue_amount, 2)

)

select * from revenue_mismatch
