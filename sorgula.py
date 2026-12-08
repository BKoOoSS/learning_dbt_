"""DuckDB'ye SQL atip sonucu terminalde tablo olarak gosteren kucuk arac.

Kullanim:
    python sorgula.py "select * from main_marts.dim_customers limit 5"
    python sorgula.py "select count(*) from main_raw.raw_orders"
    python sorgula.py            (arguman vermezsen ornek sorgulari calistirir)
"""
import sys
from pathlib import Path

import duckdb

VERITABANI = Path(__file__).resolve().parent / "dev.duckdb"

ORNEK_SORGULAR = [
    (
        "Tablolar (hangi semada ne var?)",
        """
        select table_schema, table_name
        from information_schema.tables
        where table_schema like 'main%' or table_schema = 'snapshots'
        order by table_schema, table_name
        """,
    ),
    (
        "Musteri segmentleri",
        """
        select customer_segment, count(*) as musteri_sayisi,
               round(sum(lifetime_revenue), 2) as toplam_ciro
        from main_marts.dim_customers
        group by customer_segment
        order by toplam_ciro desc
        """,
    ),
    (
        "Kategori bazinda ciro (sadece completed siparisler)",
        """
        select category,
               round(sum(revenue_amount), 2) as ciro,
               sum(quantity)                 as adet
        from main_marts.fact_order_items
        where is_completed
        group by category
        order by ciro desc
        """,
    ),
]


def calistir(con: duckdb.DuckDBPyConnection, baslik: str, sql: str) -> None:
    print(f"\n=== {baslik} ===")
    print(f"SQL: {' '.join(sql.split())}\n")
    try:
        print(con.sql(sql))
    except Exception as hata:  # noqa: BLE001 - kullaniciya gostermek icin
        print(f"HATA: {hata}")


def main() -> int:
    if not VERITABANI.exists():
        print(f"HATA: {VERITABANI.name} bulunamadi.")
        print("Once su komutlari calistir:  dbt seed  ve  dbt run")
        return 1

    con = duckdb.connect(str(VERITABANI), read_only=True)

    if len(sys.argv) > 1:
        calistir(con, "Sonuc", " ".join(sys.argv[1:]))
    else:
        print(f"Veritabani: {VERITABANI}")
        print("(arguman verirsen kendi sorgunu calistirabilirsin)")
        for baslik, sql in ORNEK_SORGULAR:
            calistir(con, baslik, sql)

    con.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
