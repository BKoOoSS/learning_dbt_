{# -------------------------------------------------------------------------
   KDV hesaplayan basit bir Jinja makrosu.

   Makro = tekrar kullanılabilir SQL/Jinja parçası. Python'daki fonksiyon gibi.

   Kullanımı bir model içinde:
       {{ kdv_dahil('net_amount', 0.20) }} as net_amount_with_vat

   Not: dbt projelerinde "iş kuralı" makroya gömülmek yerine modele yazılır;
   makrolar daha çok kod tekrarını azaltmak için kullanılır. Burası sadece
   makronun nasıl çalıştığını görmen için basit bir örnek.
   ------------------------------------------------------------------------- #}

{% macro kdv_dahil(kolon, oran=0.20) %}

    round({{ kolon }} * (1 + {{ oran }}), 2)

{% endmacro %}


{# -------------------------------------------------------------------------
   Para biçimlendirme yardımcısı: 1234.5 -> '₺1.234,50'
   (DuckDB'de printf kullanarak)
   ------------------------------------------------------------------------- #}

{% macro tl_formatla(kolon) %}

    printf('₺%,.2f', coalesce({{ kolon }}, 0))

{% endmacro %}
