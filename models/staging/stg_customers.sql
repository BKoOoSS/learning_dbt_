-- ---------------------------------------------------------------------------
-- KATMAN 1: STAGING (temizlik katmanı)
--
-- Kural: staging modellerinde İŞ MANTIĞI olmaz.
-- Yapılanlar: kolon isimlerini standartlaştır, tip dönüşümü yap, hafif temizlik.
-- Materyalizasyon: view (her sorguda güncel veriyi okur, disk kaplamaz).
-- ---------------------------------------------------------------------------
with source as (

    select * from {{ source('raw', 'raw_customers') }}

),

renamed as (

    select
        customer_id,
        first_name,
        last_name,

        -- Boş isimleri tek yerde düzeltiyoruz ki üst katmanlar null kontrolü yapmasın.
        coalesce(nullif(trim(first_name), ''), 'Bilinmiyor') as first_name_clean,

        -- Ad + soyad tek kolonda: raporlarda sık kullanılan bir alan.
        coalesce(nullif(trim(first_name), ''), 'Bilinmiyor')
            || ' ' || coalesce(last_name, '')               as full_name,

        lower(trim(email))                                  as email,
        country,
        city,
        cast(signup_date as date)                           as signup_date,
        cast(is_active as boolean)                          as is_active

    from source

)

select * from renamed
