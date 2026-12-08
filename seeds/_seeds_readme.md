Buradaki CSV dosyaları, gerçek bir kaynak sistemin (uygulama veritabanı, ERP, e-ticaret paneli) yerine geçen sahte verilerdir.

`dbt seed` komutu bu dosyaları okuyup DuckDB içinde `raw` şemasında tablo olarak oluşturur:

| Dosya | Tablo | Açıklama |
|---|---|---|
| raw_customers.csv | raw.raw_customers | 15 müşteri (biri eksik adlı, biri yabancı ülkeden) |
| raw_products.csv | raw.raw_products | 12 ürün, farklı kategori ve fiyatlarda |
| raw_orders.csv | raw.raw_orders | 24 sipariş (completed / cancelled / returned) |
| raw_order_items.csv | raw.raw_order_items | Sipariş satırları, adet ve indirim oranı |

Veride bilerek bırakılan "kirli" noktalar (temizliği staging katmanında yapacaksın):

1. `raw_orders.order_id = 1021` satırında `customer_id = 999` var, ama böyle bir müşteri yok.
2. `raw_customers.customer_id = 15` kaydında `first_name` boş.
3. Tarihler CSV'de metin olarak geliyor; dbt seed bunları `DATE` tipine çevirir ama
   `order_date` ile `signup_date` farklı formatlarda gelebilir.
4. Para birimi değerleri `DECIMAL` olarak gelir; yuvarlama işini stil katmanında yapacağız.
