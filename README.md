# dbt Öğrenme Projesi — Adım Adım Rehber

> Bu proje **sıfırdan dbt öğrenmek** için hazırlanmış, çalışan bir mini veri ambarıdır.
> Veritabanı olarak **DuckDB** kullanılır: sunucu kurulumu gerekmez, tüm veritabanı
> tek bir `dev.duckdb` dosyasıdır.

---

## İçindekiler

1. [Bu proje ne yapıyor?](#1-bu-proje-ne-yapıyor)
2. [Kurulum](#2-kurulum)
3. [Klasör yapısı](#3-klasör-yapısı)
4. [Adım 1 — Bağlantıyı doğrula](#adım-1--bağlantıyı-doğrula-dbt-debug)
5. [Adım 2 — Ham veriyi yükle](#adım-2--ham-veriyi-yükle-dbt-seed)
6. [Adım 3 — Modelleri çalıştır](#adım-3--modelleri-çalıştır-dbt-run)
7. [Adım 4 — Veriyi sorgula](#adım-4--veriyi-sorgula)
8. [Adım 5 — Testleri çalıştır](#adım-5--testleri-çalıştır-dbt-test)
9. [Adım 6 — Dokümantasyon ve lineage](#adım-6--dokümantasyon-ve-lineage)
10. [Adım 7 — Snapshot ile geçmiş](#adım-7--snapshot-ile-geçmiş)
11. [Adım 8 — Kendi modelini yaz](#adım-8--kendi-modelini-yaz)
12. [Komut kopya kâğıdı](#komut-kopya-kâğıdı)
13. [Sık yapılan hatalar](#sık-yapılan-hatalar)
14. [Sonraki adımlar](#sonraki-adımlar)

---

## 1. Bu proje ne yapıyor?

Bir e-ticaret şirketinin ham verisini alıp **raporlanabilir bir veri ambarına** çevirir:

```
seeds/*.csv   ← ham veri (kaynak sistemin yerine geçer)
      │
      ▼  dbt seed
   main_raw          ham tablolar: raw_customers, raw_orders, raw_products, raw_order_items
      │
      ▼  dbt run
   main_staging      ★ KATMAN 1 — temizlik (view)
      │              stg_customers, stg_orders, stg_order_items, stg_products
      ▼
   main_intermediate ★ KATMAN 2 — birleştirme + toplama (view)
      │              int_order_items_enriched, int_orders_aggregated
      ▼
   main_marts        ★ KATMAN 3 — sunum katmanı (table)  ← BI araçları burayı okur
                     dim_customers, dim_products, fact_orders, fact_order_items
```

**Neden katmanlar var?**

| Katman | Sorumluluğu | İçinde iş kuralı var mı? |
|---|---|---|
| staging | Kolon adlarını düzelt, tip dönüştür, hafif temizlik | **Hayır** |
| intermediate | Tabloları birleştir, tekrar kullanılan hesapları yap | Evet, ama tekrar kullanılabilir |
| marts | İş diline yakın boyut/fact tabloları | Evet, raporlama kuralları |

Bu ayrım sayesinde: hata hangi katmanda olduğunu hemen anlarsın, aynı temizlik
kodunu 10 kere yazmazsın, iş kuralları tek yerde durur.

---

## 2. Kurulum

### Her yeni terminalde (tek satır)

```powershell
cd c:\Users\065858\Desktop\Projects\learning_dbt
.venv\Scripts\Activate.ps1
```

Komut satırının başında `(.venv)` görürsen hazırsın.

> **PowerShell "script çalıştırma engellendi" diyorsa:**
> ```powershell
> Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
> .venv\Scripts\Activate.ps1
> ```

> **Aktivasyonla hiç uğraşmak istemiyorsan:** `.\dbt.cmd run` kullan.
> Bu dosya sanal ortamı ve `DBT_PROFILES_DIR` ayarını senin yerine yapar.

### Sıfırdan kurulum (başka makinede tekrar etmek istersen)

```powershell
uv venv --python 3.12 .venv
uv pip install --system-certs --python .venv\Scripts\python.exe dbt-duckdb
.\dbt.cmd deps        # packages.yml'deki dbt_utils paketini indirir
```

- `--system-certs` → şirket ağındaki "invalid peer certificate" hatasını çözer.
- **Python 3.12 şart.** Bu makinede Python 3.15 varsayılan ama dbt-core henüz onu
  desteklemiyor; `py -0p` ile kurulu sürümleri görebilirsin.
- `.venv\Scripts\Activate.ps1` yerine `.\dbt.cmd` kullanmak için aktivasyona
  hiç gerek yok (bu makinede script çalıştırma kapalı, aşağıya bak).

Bu proje için kurulan sürümler:
`dbt-core 1.12.8`, `dbt-duckdb 1.11.1`, `duckdb 2.0.1`, `dbt_utils 1.4.2`

---

## 3. Klasör yapısı

```
learning_dbt/
│
├── dbt_project.yml          ★ kimlik kartı: proje adı, klasörler, katman ayarları
├── profiles.yml             ★ hangi veritabanına bağlanılacak (DuckDB)
├── packages.yml               dış paketler (dbt_utils)
├── dbt.cmd                    kolay çalıştırma kısayolu (ortamı ayarlar)
├── run_dbt.py                 Python'dan dbt çalıştırma yardımcısı
├── sorgula.py                 DuckDB'ye SQL atma aracı
├── ssl_teshis.py              SSL/sertifika sorununu teşhis eder
├── sertifika_duzelt.py        kurumsal CA paketi üretir
├── certs/                     üretilen sertifika paketi (otomatik)
├── dev.duckdb                 tüm veritabanın (otomatik oluşur, git'e girmez)
│
├── seeds/                     "kaynak sistem" — ham CSV'ler
│   ├── raw_customers.csv          15 müşteri
│   ├── raw_orders.csv             24 sipariş
│   ├── raw_order_items.csv        33 sipariş satırı
│   ├── raw_products.csv           12 ürün
│   └── _seeds_readme.md           verideki kasten bozuk noktalar
│
├── models/                    ★ TÜM dbt MANTIĞI
│   ├── staging/
│   │   ├── _sources.yml           kaynak tanımı + kaynak testleri
│   │   ├── stg_customers.sql
│   │   ├── stg_orders.sql
│   │   ├── stg_order_items.sql
│   │   └── stg_products.sql
│   ├── intermediate/
│   │   ├── int_order_items_enriched.sql
│   │   └── int_orders_aggregated.sql
│   └── marts/
│       ├── _marts.yml             model açıklamaları + testler
│       ├── dim_customers.sql
│       ├── dim_products.sql
│       ├── fact_orders.sql
│       └── fact_order_items.sql
│
├── macros/                    tekrar kullanılabilir SQL parçaları
│   ├── helpers.sql                kdv_dahil(), tl_formatla()
│   └── test_positive_values.sql   kendi yazdığın custom test
│
├── tests/                     singular testler (dosya = kural)
│   ├── assert_completed_orders_revenue_matches_net_amount.sql
│   └── assert_order_totals_reconcile_with_line_items.sql
│
├── snapshots/
│   └── customers_snapshot.sql SCD Type 2 — zaman içindeki değişim
│
└── target/                    dbt'nin ürettiği derlenmiş SQL (otomatik)
```

★ = en çok dokunacağın dosyalar.

### Kurumsal ağ / sertifika sorunu (bu makineye özel)

Bu bilgisayar **şirket bilgisayarı** ve ağda TLS denetimi (TLS inspection / DLP) var.
Ağdaki her HTTPS bağlantısı şirketin cihazı tarafından çözülüp yeniden imzalanıyor:

```
pypi.org sertifikasını imzalayan:  CRYPTTECH VATOS DLP CA 3     ← şirketin cihazı
```

Bunun sonucu iki farklı davranış oluşuyor:

| Araç | Sertifika kaynağı | Sonuç |
|---|---|---|
| Python `ssl` | Windows sertifika deposu (65 CA) → şirket CA'sı **var** | ✅ Çalışır |
| `requests`, `pip`, `dbt deps` | `certifi` paketindeki gömülü liste (113 CA) → şirket CA'sı **yok** | ❌ `CERTIFICATE_VERIFY_FAILED` |

Yani **engellenmiyorsun**, sadece dbt/requests şirketin sertifikasını tanımıyor.
Google/Intune ile de kapatılmamış — çözümü var ve uygulandı:

```powershell
python sertifika_duzelt.py
```

Bu script Windows deposundaki **90 ek sertifikayı** certifi listesine ekleyip
`certs\kurumsal-ca-bundle.pem` dosyasını üretir (203 CA). Sonrasında:

```powershell
.\dbt.cmd deps      # dbt.cmd REQUESTS_CA_BUNDLE'ı kendisi ayarlar
```

Doğrulandı: `dbt deps` → `Installed dbt-labs/dbt_utils 1.4.2`, `DEPS_EXIT=0`.

> **Manuel kullanım** (dbt.cmd yerine doğrudan `dbt` çağırırsan):
> ```powershell
> $env:REQUESTS_CA_BUNDLE = "$PWD\certs\kurumsal-ca-bundle.pem"
> $env:PIP_CERT = "$PWD\certs\kurumsal-ca-bundle.pem"
> ```

> **Kalıcı yapmak istersen** (her terminalde tekrar yazmamak için):
> ```powershell
> [Environment]::SetEnvironmentVariable('REQUESTS_CA_BUNDLE', "$PWD\certs\kurumsal-ca-bundle.pem", 'User')
> ```
> Bu kullanıcı düzeyinde bir ayardır, yönetici hakkı gerektirmez.

### `dbt deps` yine de hata veriyorsa: `certifi` listesini kalıcı olarak yamala

`dbt.cmd` sertifikayı **sadece o PowerShell penceresi** için ayarlar. VS Code
görevi, `_build_all.cmd` benzeri bir kısayol veya doğrudan `dbt deps` çağrısı bu
değişkeni görmez ve hata geri gelir:

```
External connection exception occurred: HTTPSConnectionPool(host='hub.getdbt.com', port=443):
Max retries exceeded with url: /api/v1/index.json (Caused by SSLError(SSLCertVerificationError(
1, '[SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed: unable to get local issuer certificate
```

Kalıcı çözüm: sanal ortamdaki `certifi` listesinin üzerine kurumsal paketi yaz.
Böylece `REQUESTS_CA_BUNDLE` hiç gerekmez.

```powershell
.venv\Scripts\python.exe certifi_yamala.py    # 113 CA -> 203 CA, cacert.pem.orig yedeklenir
dbt deps                                      # artık ortam değişkeni olmadan çalışır
```

Doğrulanmış sonuç: `hub.getdbt.com -> HTTP 200`, `dbt deps -> Installed from version 1.4.2`.

> `certifi` paketi güncellenirse `cacert.pem` yerine yenisi gelir; aynı script'i
> tekrar çalıştırmak yeterlidir (`certifi` güncellemesi pip install sırasında olur).

Aynı durum `pypi.org` için de geçerlidir: `hub.getdbt.com` ve `pypi.org` ikisi de
DLP cihazı tarafından yeniden imzalandığı için tek paket ikisini de kapsar.

### PowerShell "running scripts is disabled" hatası

Ayrı ve gerçek bir kısıt: `Set-ExecutionPolicy` tüm seviyelerde **`Undefined`**.
Windows istemcilerinde `Undefined` = **`Restricted`** olduğu için
`.venv\Scripts\Activate.ps1` çalışmıyor.

**Çözüm 1 (önerilen, yönetici gerekmez, sadece o pencere için):**

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.venv\Scripts\Activate.ps1
```

**Çözüm 2 (aktivasyona hiç gerek yok):**

```powershell
.\dbt.cmd build
```

**Çözüm 3 (kalıcı, yönetici gerekmez — sadece senin kullanıcın için):**

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

> `MachinePolicy` / `UserPolicy` **`Undefined`** olduğu için grup ilkesi (GPO) ile
> kilitlenmemişsin. Yani bu değişiklik şirket yönetimi tarafından engellenmez.
> Yine de kurumsal politika gereği önce BT'ye sormak istersen, Çözüm 2 hiçbir
> güvenlik ayarını değiştirmez — en güvenli yol.



---

## Adım 1 — Bağlantıyı doğrula (`dbt debug`)

Her şeyden önce dbt'nin veritabanına bağlanabildiğini kontrol et:

```powershell
dbt debug
```

Beklenen çıktı:

```
Configuration:
  profiles.yml file [OK found and valid]
  dbt_project.yml file [OK found and valid]
Connection:
  connection test: [OK connection ok]
All checks passed!
```

**Hata alırsan:** `profiles.yml` bulunamamıştır. Proje kökünde duruyor ama dbt onu
`~/.dbt/` içinde arar. Yolunu göstermen gerekir:

```powershell
$env:DBT_PROFILES_DIR = "."
dbt debug
```

`.\dbt.cmd debug` kullanırsan bu ayar otomatik yapılır.

**Kavram:** `profiles.yml` = bağlantı bilgisi (dosya yolu, kimlik, şifre).
`dbt_project.yml` = proje bilgisi (klasörler, materyalizasyon).
İkisi ayrıdır çünkü aynı proje farklı ortamlarda (dev/prod) farklı veritabanına bağlanır.

---

## Adım 2 — Ham veriyi yükle (`dbt seed`)

`seeds/` klasöründeki CSV'leri veritabanına tablo olarak yükler:

```powershell
dbt seed
```

Beklenen çıktı:

```
1 of 4 OK loaded seed file main_raw.raw_customers ......... [INSERT 15 in 0.12s]
3 of 4 OK loaded seed file main_raw.raw_orders ............ [INSERT 24 in 0.13s]
2 of 4 OK loaded seed file main_raw.raw_order_items ....... [INSERT 33 in 0.13s]
4 of 4 OK loaded seed file main_raw.raw_products .......... [INSERT 12 in 0.12s]
Completed successfully
Done. PASS=4 WARN=0 ERROR=0 SKIP=0 TOTAL=4
```

Dikkat: tablolar **`main_raw`** şemasına yazıldı, `raw` değil. Sebebini
[Adım 4](#adım-4--veriyi-sorgula) içindeki "şema isimleri" bölümünde açıkladım.

**Kavram:** `dbt seed` = küçük referans/test verisini versiyonlanmış CSV'den yükleme.
Ülke listesi, kategori eşlemesi, test verisi için idealdir. Büyük veri için kullanılmaz
(onun yerine `sources` + bir extract/load aracı kullanılır).

> CSV'nin kolon yapısı değişirse: `dbt seed --full-refresh`

---

## Adım 3 — Modelleri çalıştır (`dbt run`)

Bütün modelleri bağımlılık sırasına göre çalıştırır:

```powershell
dbt run
```

Beklenen çıktı (10 model):

```
1 of 10 OK created sql view model main_staging.stg_customers ....... [CREATE VIEW in 0.11s]
...
10 of 10 OK created sql table model main_marts.fact_orders ......... [SELECT 24 in 0.06s]
Done. PASS=10 WARN=0 ERROR=0 SKIP=0 TOTAL=10
```

**Burada olan sihir:** Modellerin içinde hiç tablo adı yazmadık, `{{ ref('stg_orders') }}`
yazdık. dbt bu referansları takip ederek **doğru çalışma sırasını kendisi bulur**.

Ham SQL yazsaydın şu riskler olurdu:
- `stg_orders` oluşmadan `int_orders_aggregated` çalışabilirdi
- Şema adı değişince 15 dosyayı elle düzeltmen gerekirdi
- Hangi tablonun hangisinden geldiğini kimse bilemezdi

### Seçiciler (`--select`) — çok işine yarayacak

```powershell
dbt run --select stg_orders          # sadece bir model
dbt run --select staging             # sadece bir klasör (katman)
dbt run --select +fact_orders        # fact_orders + TÜM üst bağımlılıkları
dbt run --select fact_orders+        # fact_orders + TÜM alt bağımlılıkları
dbt run --select stg_orders+         # stg_orders ve ondan türeyen her şey
dbt run --exclude stg_customers      # hariç tut
dbt run --full-refresh               # tabloları sıfırdan oluştur
```

`+` işaretini ezberle: **`+model` = "yukarı doğru her şey"**, **`model+` = "aşağı doğru her şey"**.
Geliştirme yaparken `dbt run --select +fact_orders` komutu hayat kurtarır.

### Materyalizasyon farkı

| Materyalizasyon | Ne yapar | Nerede kullandık |
|---|---|---|
| `view` | Sadece sorgu tanımı saklanır, her okumada çalışır | staging, intermediate |
| `table` | Sorgu çalışır, sonuç diske yazılır | marts |
| `ephemeral` | Tablo/view oluşmaz, CTE gibi davranır | (deneyebilirsin) |
| `incremental` | Sadece yeni/değişen satırları ekler | (sonraki adım) |

Bunu `dbt_project.yml` içindeki `+materialized` satırlarıyla katman bazında ayarladık.

---

## Adım 4 — Veriyi sorgula

dbt veriyi yazdı ama görmedin. En kolay yol:

```powershell
python sorgula.py
```

Argüman vermezsen 3 örnek sorgu çalıştırır. Kendi sorgunu da gönderebilirsin:

```powershell
python sorgula.py "select * from main_marts.dim_customers limit 5"
python sorgula.py "select customer_segment, count(*) from main_marts.dim_customers group by 1"
```

### Şema isimleri — dbt'nin en çok kafa karıştıran kuralı

`profiles.yml`'de hedef şema `main`. `dbt_project.yml`'de her katmana `+schema` verdik:

| Katman | `+schema` | Gerçek şema adı |
|---|---|---|
| seeds | `raw` | `main_raw` |
| staging | `staging` | `main_staging` |
| intermediate | `intermediate` | `main_intermediate` |
| marts | `marts` | `main_marts` |

Kural: **`<hedef_şema>_<custom_schema>`**. dbt bu ikisini birleştirir.

**Ama `source()` birleştirmez.** Bu yüzden `_sources.yml` içinde `schema: raw` yazsaydık
dbt `dev.raw.raw_orders` arar ve "table not found" hatası verirdi. Bunu şöyle çözdük:

```yaml
schema: "{{ target.schema ~ '_raw' }}"
```

Bu satır "hedef şema neyse sonuna `_raw` ekle" demek. Hedef şemayı değiştirsen bile çalışır.

Tüm tabloları listelemek için:

```powershell
python sorgula.py "select table_schema, table_name from information_schema.tables where table_schema like 'main%' order by 1,2"
```

---

## Adım 5 — Testleri çalıştır (`dbt test`)

Verinin gerçekten doğru olduğunu kontrol et. **dbt'nin en değerli özelliği budur.**

```powershell
dbt test
```

Bu projede **40 test** var, 5 çeşit:

| Test tipi | Nerede tanımlı | Ne kontrol eder |
|---|---|---|
| `unique` / `not_null` | `_sources.yml`, `_marts.yml` | Tekrar eden veya boş anahtar var mı? |
| `accepted_values` | `_marts.yml` | `status` sadece izinli değerleri mi alıyor? |
| `relationships` | `_marts.yml` | `fact_orders.customer_id` gerçekten `dim_customers`'ta var mı? |
| singular test (SQL) | `tests/` | "Ciro = net tutar" gibi kendi iş kuralın |
| custom generic test | `macros/test_positive_values.sql` | "Tutar pozitif mi?" |

### Beklenen sonuç: 1 WARN

```
54 of 55 PASS ...
55 of 55 WARN 1 relationships_fact_orders_customer_id__customer_id__ref_dim_customers_
Completed with 1 warning:
Done. PASS=54 WARN=1 ERROR=0 SKIP=0 TOTAL=55
```

**Neden uyarı var?** `seeds/raw_orders.csv` içinde `order_id = 1021` satırının
`customer_id` değeri `999`, ama öyle bir müşteri yok. Bu tam olarak
**referential integrity** hatasıdır ve dbt testi yakaladı.

> Bu, projeye **bilerek** konmuş bir tuzak. Yani test "çalışıyor" kanıtı budur —
> her şey yeşil olsaydı testin gerçekten bir şey yakalayıp yakalamadığını bilemezdin.

### severity: warn vs error

`_marts.yml` içinde bu testin altında şu satır var:

```yaml
config:
  severity: warn
```

Bu iki satırı **sil** ve tekrar çalıştır:

```powershell
dbt test --select fact_orders
```

Artık **ERROR** veriyor. Farkı gör:

- `warn` → uyarır, devam eder, `dbt build` zinciri durmaz
- `error` → durdurur (varsayılan), bağımlı modeller çalışmaz

`warn` ne zaman kullanılır? Veri kalitesi sorununun bilindiği ama hemen
düzeltilemediği durumlarda (ör. eski bir sistemden gelen bilinen kirli kayıt).
Bu satırı geri eklemeyi unutma.

### Gerçek çözüm alıştırması

Bozuk satırı veri ambarına sokmamak için iki yaklaşım var, ikisini de dene:

**1. Staging'de filtrele** — `stg_orders.sql` içindeki `from source` satırını şöyle değiştir:

```sql
from source
where customer_id in (select customer_id from {{ source('raw', 'raw_customers') }})
```

Sonra `dbt run --select stg_orders+` ve `dbt test --select fact_orders`.
Uyarı kaybolur ama sipariş de kaybolur. Bu bir **iş kararıdır**: kayıp mı,
yoksa "Bilinmeyen Müşteri" olarak mı tutmak istiyorsun?

**2. "Bilinmeyen müşteri" satırı ekle** — genelde tercih edilen yol:
`dim_customers`'a `customer_id = -1, full_name = 'Bilinmeyen'` satırı ekle ve
`fact_orders`'ta `left join` sonrası `coalesce(c.customer_id, -1)` kullan.
Böylece ciro kaybolmaz, sadece "bilinmeyen" etiketiyle görünür.

### Tek bir testi çalıştırma

```powershell
dbt test --select fact_orders          # bir modele ait testler
dbt test --select source:raw           # sadece kaynak testleri
dbt test --select test_type:singular   # sadece tests/ klasöründekiler
dbt test --store-failures              # başarısız satırları tabloya yaz (incele!)
```

`--store-failures` çok faydalı: testi geçemeyen **satırların kendisini** veritabanına
`dbt_test__audit` şemasına yazar. Hangi kaydın bozuk olduğunu tek tek görebilirsin.

### Önemli komut: `dbt build`

`seed` + `run` + `test` + `snapshot` hepsini **bağımlılık sırasına göre** çalıştırır.
Bir modelin testi başarısız olursa ona bağımlı modeller **çalıştırılmaz** (SKIP).
Boşaltılmış verinin marts katmanına sızmasını bu şekilde engellersin:

```powershell
dbt build
```

Bu projede çalıştırdığımızda gerçek sonuç:

```
Found 4 seeds, 10 models, 1 snapshot, 40 data tests, 4 sources
Done. PASS=54 WARN=1 ERROR=0 SKIP=0 TOTAL=55
```



---

## Adım 6 — Dokümantasyon ve lineage

dbt, modellerini ve testlerini otomatik olarak dokümante eder:

```powershell
dbt docs generate
dbt docs serve
```

Tarayıcıda `http://localhost:8080` açılır. Orada:

**1. Lineage grafiği (soy ağacı)** — sağ alttaki yeşil düğmeye bas.
Hangi model hangisinden besleniyor, tek bakışta gör:

```
raw_order_items → stg_order_items → int_order_items_enriched → fact_order_items
raw_orders      → stg_orders      → int_orders_aggregated    → fact_orders
                                                             → dim_customers
raw_customers   → stg_customers   ───────────────────────────→ dim_customers
raw_products    → stg_products    ───────────────────────────→ dim_products
```

Bu grafiği bir kez gördüğünde `ref()`'in neden manuel `FROM tablo_adi` yazmaktan
kat kat iyi olduğunu anlayacaksın: **bağımlılık ağını dbt senin için çiziyor.**

**2. Katalog** — her modelin kolonları, tipleri, açıklamaları, satır sayıları.
`_marts.yml` ve `_sources.yml` içindeki `description:` alanları burada görünür.
İyi bir dbt projesinde açıklamalar modelin kendisi kadar önemlidir.

**3. Kaynaklar ve testler** — hangi test nerede tanımlı, hangisi kaynağa bağlı.

> `dbt docs serve` çalışırken terminali kapatma; durdurmak için CTRL+C.

---

## Adım 7 — Snapshot ile geçmiş

**Problem:** `dbt run` tabloyu silip yeniden yazar. Bir müşteri şehir değiştirirse
eski bilgi kaybolur. "Bu müşteri geçen ay hangi şehirdeydi?" sorusunu cevaplayamazsın.

**Çözüm:** Snapshot (SCD Type 2 — yavaş değişen boyut).

```powershell
dbt snapshot
```

Şimdi deneyelim. `seeds/raw_customers.csv` içinde müşteri 1'in şehri `İstanbul`.
Dosyayı aç, o satırdaki `İstanbul` değerini `Ankara` yap, sonra:

```powershell
dbt seed --select raw_customers
dbt snapshot
python sorgula.py "select customer_id, city, dbt_valid_from, dbt_valid_to from snapshots.customers_snapshot where customer_id = 1"
```

İki satır göreceksin:

| customer_id | city | dbt_valid_from | dbt_valid_to |
|---|---|---|---|
| 1 | İstanbul | 2026-12-08 ... | 2026-12-08 ... *(kapanış)* |
| 1 | Ankara | 2026-12-08 ... | **NULL** *(hâlâ geçerli)* |

**`dbt_valid_to` = NULL** olan satır **şu anda geçerli** olan kayıttır.
Bu, veri ambarında "point-in-time" (belirli bir andaki durum) sorgularının temelidir:

```sql
-- 1 Kasım 2024'te müşteri 1 hangi şehirdeydi?
select city
from snapshots.customers_snapshot
where customer_id = 1
  and dbt_valid_from <= date '2024-11-01'
  and (dbt_valid_to > date '2024-11-01' or dbt_valid_to is null);
```

**Öğrenilen kavramlar:**

| Ayar | Anlamı |
|---|---|
| `unique_key` | Satırı tanımlayan anahtar (`customer_id`) |
| `strategy='check'` | `check_cols` içindeki kolonlar değişince yeni versiyon açar |
| `strategy='timestamp'` | Kaynaktaki `updated_at` kolonuna bakar (daha verimli) |
| `check_cols=[...]` | Sadece bu kolonların değişimini takip et |

`timestamp` stratejisi gerçek hayatta daha yaygın: kaynak sistemde `updated_at` varsa
onu kullanmak çok daha hızlıdır (her satırı karşılaştırmak yerine tarihe bakar).

> **Not:** `dbt build` snapshot'ları da çalıştırır — build loglarında
> `OK snapshotted snapshots.customers_snapshot` satırını göreceksin.

---

## Adım 8 — Kendi modelini yaz

Artık sıra sende. Öneri: **aylık kategori cirosu**.

`models/marts/kategori_aylik_ciro.sql` dosyasını oluştur:

```sql
with order_items as (

    select * from {{ ref('fact_order_items') }}

),

aggregated as (

    select
        order_month,
        category,
        round(sum(revenue_amount), 2) as ciro,
        sum(quantity)                 as adet,
        count(distinct order_id)      as siparis_sayisi
    from order_items
    where is_completed
    group by order_month, category

)

select * from aggregated
```

Sonra:

```powershell
dbt run --select kategori_aylik_ciro
python sorgula.py "select * from main_marts.kategori_aylik_ciro order by order_month, ciro desc"
```

### `ref()` gerçekte neye dönüşüyor? (`dbt compile`)

`dbt run` çalıştırmadan SQL'in derlenmiş hâlini gör:

```powershell
dbt compile --select kategori_aylik_ciro
```

Sonucu şurada bulacaksın:
`target/compiled/learning_dbt/models/marts/kategori_aylik_ciro.sql`

Dosyayı aç: **`{{ ref('fact_order_items') }}` yerine gerçek şema ve tablo adının**
(`main_marts.fact_order_items`) yazıldığını göreceksin.

**dbt'nin temel fikri tam olarak budur:** sen `ref()` yazarsın, dbt gerçek adresleri
üretir. Şema değişse bile senin kodun aynı kalır.

### Yeni test ekle

`_marts.yml` dosyasının sonuna ekle:

```yaml
  - name: kategori_aylik_ciro
    description: "Ay × kategori bazında ciro."
    columns:
      - name: ciro
        data_tests:
          - not_null
          - positive_values      # macros/test_positive_values.sql
```

```powershell
dbt test --select kategori_aylik_ciro
```

### Macroyu dene

`macros/helpers.sql` içinde iki makro var. Bir modelde şöyle kullanılır:

```sql
select
    category,
    {{ kdv_dahil('sum(revenue_amount)', 0.20) }} as kdv_dahil_ciro,
    {{ tl_formatla('sum(revenue_amount)') }}     as ciro_gorunum
from {{ ref('fact_order_items') }}
group by category
```

`dbt compile --select <model>` ile makronun ürettiği SQL'i inceleyebilirsin.

---

## Komut kopya kâğıdı

```powershell
# --- Ön hazırlık ---
.venv\Scripts\Activate.ps1           # sanal ortamı aç
$env:DBT_PROFILES_DIR = "."          # profiles.yml proje kökünde
dbt debug                             # bağlantıyı test et

# --- Ana komutlar ---
dbt seed                              # CSV -> veritabanı
dbt run                               # modelleri oluştur
dbt test                              # veri kalitesini kontrol et
dbt snapshot                          # geçmişi yakala
dbt build                             # hepsi, doğru sırada
dbt docs generate                     # dokümantasyon + catalog.json üret
dbt docs serve                        # localhost:8080'de aç
dbt deps                              # packages.yml'deki paketleri indir

# --- Seçiciler ---
dbt run --select stg_orders           # tek model
dbt run --select staging              # tek katman (klasör)
dbt run --select +fact_orders         # model + üst bağımlılıkları
dbt run --select fact_orders+         # model + alt bağımlılıkları
dbt run --select @stg_orders          # model + hem üst hem alt
dbt run --exclude stg_customers       # hariç tut
dbt run --full-refresh                # tabloları sıfırla

# --- İnceleme / hata ayıklama ---
dbt compile --select model_adi        # derlenmiş SQL -> target/compiled/
dbt show --select model_adi           # modelin satırlarını terminalde göster
dbt ls                                # tüm model/kaynak/test listesi
dbt ls --select staging --resource-type model
dbt build --fail-fast                 # ilk hatada dur
dbt test --store-failures             # başarısız satırları tabloya yaz
dbt run --select model_adi --debug    # ayrıntılı log

# --- Değişken ve ortam ---
dbt run --vars '{"baslangic_tarihi": "2024-01-01"}'   # Jinja'da var() ile okunur
dbt run --target deneme               # profiles.yml'deki başka bir çıktı
dbt run --threads 8                   # paralel thread sayısını değiştir
```

Kabuk kısayolu olarak `.\dbt.cmd <komut>` kullanabilirsin — sanal ortam ve
`DBT_PROFILES_DIR` ayarını kendisi yapar: `.\dbt.cmd run --select staging`

---

## Sık yapılan hatalar

### `Could not find profile named 'learning_dbt'`
`profiles.yml` bulunamadı, dbt onu `~/.dbt/` içinde arıyor.
**Çözüm:** `$env:DBT_PROFILES_DIR = "."` veya `.\dbt.cmd` kullan.

### `Compilation Error: 'ref' is undefined`
Yanlış klasörde çalışıyorsun. `dbt_project.yml` dosyasının bulunduğu dizinde olmalısın.

### `Table with name raw_orders does not exist` / `Catalog Error`
İki olası sebep:
1. `dbt seed` hiç çalıştırılmadı → önce onu çalıştır.
2. Kaynak şema adı uyuşmuyor → `_sources.yml` içinde `schema:` satırı
   `"{{ target.schema ~ '_raw' }}"` olmalı (bu projede böyle düzeltildi).

### `dbt run` → "Nothing to do"
Seçici hiçbir modeli eşleştirmedi. `dbt ls` ile gerçek model adlarını gör.
Sık sebepler: yazım hatası (`stg_orders` yerine `stg_order`), yanlış klasör adı,
dosyanın `.sql` uzantılı olmaması.

### Model değişti ama tablo güncellenmedi / `Binder Error: column not found`
`table` materyalizasyonu sütun yapısı değişince kendini güncelleyemez.
**Çözüm:** `dbt run --full-refresh --select model_adi`

### `Duplicate model name`
İki model aynı isimde olamaz — farklı klasörlerde olsalar bile. dbt model adını
**dosya adından** alır, klasörden değil. Birini yeniden adlandır.

### `dbt deps` → `SSLCertVerificationError / unable to get local issuer certificate`
Kurumsal ağdaki sertifika sorunu (`CRYPTTECH VATOS DLP CA 3`). Üç kademeli çözüm:

```powershell
.venv\Scripts\python.exe sertifika_duzelt.py   # 1) paketi üret (bir kez)
.\dbt.cmd deps                                 # 2) dbt.cmd değişkeni kendisi ayarlar
.venv\Scripts\python.exe certifi_yamala.py     # 3) kalıcı: certifi listesini yamalar
dbt deps                                       #    artık değişkensiz de çalışır
```

(`uv` ile kurulum yapıyorsan `--system-certs` benzer işi yapar.)

### `dbt` komutu tanınmıyor
Sanal ortam aktive edilmemiş. `.venv\Scripts\Activate.ps1` çalıştır ya da
`.\dbt.cmd` kullan.

### Python 3.13+ ile `pip install dbt-duckdb` hatası
dbt-core henüz desteklemiyor. `py -0p` ile kurulu sürümleri listele, 3.12 ile
venv oluştur: `uv venv --python 3.12 .venv`

### Snapshot her çalıştırmada yeni satır ekliyor
`check_cols` içinde tarih/saat gibi sürekli değişen bir kolon varsa (ör. `updated_at`)
her seferinde yeni versiyon açılır. Sadece **gerçekten değişen iş kolonlarını**
`check_cols`'a koy.


---

## Sonraki adımlar

Bu projeyi bitirdiğinde sırayla denemen gerekenler:

| # | Konu | Ne yapacaksın |
|---|---|---|
| 1 | **Incremental model** | `fact_order_items`'i `materialized='incremental'` yap, `is_incremental()` ve `where order_date > (select max(...))` ekle. Farkı `dbt run` çıktısında gör. |
| 2 | **Source freshness** | `_sources.yml`'ye `loaded_at_field` + `freshness: {warn_after: {count: 12, period: hour}}` ekle, `dbt source freshness` çalıştır. |
| 3 | **Ephemeral model** | Bir modeli `{{ config(materialized='ephemeral') }}` yap. Veritabanında tablo oluşmadığını, ama `ref()` ile kullanılabildiğini gör. |
| 4 | **Gerçek kaynak** | `sources.yml`'ye `database:` ekleyerek DuckDB'deki başka bir dosyayı veya bir Postgres tablosunu kaynak olarak bağla. |
| 5 | **`state:modified+`** | `dbt build --select state:modified+` — sadece değişen modelleri ve alt bağımlılıklarını çalıştırır (CI/CD'nin temeli). |
| 6 | **Etiketler** | Modellere `{{ config(tags=['gece']) }}` ekle, `dbt run --select tag:gece` ile seç. |
| 7 | **`dbt build` + Git** | Projeyi git'e ekle (`.gitignore` hazır), bir GitHub Actions workflow'unda `dbt build` çalıştır. Bu, veri ambarının "test suite"idir. |
| 8 | **Semantic Layer** | `metrics:` tanımlayıp aynı metriği her araçta yeniden yazmamayı öğren. |

### Okuma sırası önerisi

`models/` içindeki dosyaları **verinin akış sırasına göre** oku:

```
1. seeds/_seeds_readme.md            → ham veride ne var, ne kasten bozuk
2. models/staging/_sources.yml       → kaynak tanımı + şema kuralı
3. models/staging/stg_customers.sql  → tek tablo temizliği (en basit örnek)
4. models/staging/stg_order_items.sql→ hesaplama (gross/net amount)
5. models/intermediate/int_order_items_enriched.sql → join mantığı
6. models/intermediate/int_orders_aggregated.sql    → group by + iş kuralı
7. models/marts/dim_customers.sql    → segmentasyon (case when)
8. models/marts/fact_orders.sql      → star schema'da fact tablosu
9. models/marts/_marts.yml           → testler
10. macros/, tests/, snapshots/      → ileri konular
```

---

## Yardımcı dosyalar

| Dosya | Ne yapar |
|---|---|
| `dbt.cmd` | `dbt`'yi doğru ortamla çalıştırır: `.\dbt.cmd run` |
| `sorgula.py` | DuckDB'ye SQL atıp sonucu tablo olarak gösterir |
| `run_dbt.py` | dbt'yi Python'dan çağırır, çıktıyı `_last_dbt_output.txt`'ye yazar |
| `sertifika_duzelt.py` | Windows deposundaki şirket CA'larını `certs\kurumsal-ca-bundle.pem` içine ekler |
| `certifi_yamala.py` | Bu paketi sanal ortamdaki `certifi\cacert.pem` üzerine yazar — `dbt deps` artık değişkensiz çalışır |
| `_build_all.cmd` | Kurulum doğrulaması: build + snapshot + docs + sorgu, hepsi log'a |

---

## Bu projenin doğrulanmış durumu

Kurulum sonrası gerçekten çalıştırıldı ve alınan sonuçlar:

```
dbt build     →  Found 4 seeds, 10 models, 1 snapshot, 40 data tests, 4 sources
                 Pass=54  Warn=1  Error=0  Skip=0  Total=55
dbt snapshot  →  OK snapshotted snapshots.customers_snapshot
dbt docs generate → Catalog written to target/catalog.json
```

**Bu satırların doğruladığı şey:** proje çalışıyor. `Warn=1` olan tek test ise
`seeds/raw_orders.csv` içindeki `customer_id = 999` kaydından gelen
**referential integrity** uyarısıdır — yani testlerin gerçekten bir şey
yakalayabildiğinin kanıtı.

---

**Son tavsiye:** Bu rehberi bir kez baştan sona uygula. Sonra `models/` içindeki
her `.sql` dosyasını açıp **okuyarak** ilerle. Dosyalar rastgele değil, verinin
akış sırasına göre yazıldı: `stg_*` → `int_*` → `dim_* / fact_*`.

Takıldığın yerde şu sırayı dene:

1. `dbt debug` — bağlantı sağlam mı?
2. `dbt compile --select <model>` — SQL doğru üretiliyor mu?
3. `python sorgula.py "<sorgu>"` — veri gerçekten geldi mi?
4. `dbt test --store-failures` — hangi satır bozuk?

Makrolar Jinja şablonlarıdır; Python'daki fonksiyonlara benzer.
