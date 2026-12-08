{% snapshot customers_snapshot %}

{#
------------------------------------------------------------------------------
SNAPSHOT = "Zaman içinde bu satır nasıl değişti?" sorusunun cevabı.

Normalde `dbt run` bir tabloyu silip yeniden yazar; geçmiş kaybolur.
Snapshot ise tabloyu "yavaş değişen boyut" (SCD Type 2) olarak tutar:
her değişiklikte eski satır kapatılır (dbt_valid_to dolar), yeni satır eklenir.

Bu projede örnek: bir müşterinin şehri/aktiflik durumu değişince
hem eski hem yeni hâli saklanır.

Öğrenmek için deneme:
  1)  dbt snapshot
  2)  seeds/raw_customers.csv içinde bir müşterinin city değerini değiştir
  3)  dbt seed  (raw_customers tablosunu günceller)
  4)  dbt snapshot
  5)  select * from snapshots.customers_snapshot where customer_id = 1;
      -> iki satır göreceksin: biri kapanmış, biri açık.
------------------------------------------------------------------------------
#}

    {{ config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='check',
        check_cols=['city', 'is_active', 'email']
    ) }}

    select
        customer_id,
        full_name,
        email,
        country,
        city,
        is_active
    from {{ ref('stg_customers') }}

{% endsnapshot %}
