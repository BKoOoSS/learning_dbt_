{% test positive_values(model, column_name) %}

{# -------------------------------------------------------------------------
   Kendi yazdığın (custom) generic test.

   dbt'nin hazır testleri: unique, not_null, accepted_values, relationships.
   Bu makro ise "bu kolonda 0 veya negatif değer olmasın" kuralını uygular.

   Kullanımı (schema.yml içinde):
     - name: net_amount
       data_tests:
         - positive_values

   Test mantığı: bu sorgu HERHANGİ bir satır dönerse test BAŞARISIZ olur.
   Bu yüzden "hatalı satırları" seçiyoruz.
   ------------------------------------------------------------------------- #}

select
    {{ column_name }} as failing_value
from {{ model }}
where {{ column_name }} is not null
  and {{ column_name }} <= 0

{% endtest %}
