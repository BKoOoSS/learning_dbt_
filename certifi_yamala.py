"""Sanal ortamdaki certifi listesine kurumsal CA'lari kalici olarak ekler.

SORUN
    `dbt deps` / `dbt debug` gibi komutlar requests kullanir; requests de
    dogrulama icin certifi paketinin gomulu cacert.pem dosyasini okur.
    Sirket aginda TLS inspection oldugu icin hub.getdbt.com sertifikasi
    'CRYPTTECH VATOS DLP CA 3' ile yeniden imzalanir ve certifi bunu tanimaz:

        SSLCertVerificationError: unable to get local issuer certificate

    `dbt.cmd` yalnizca o PowerShell penceresi icin REQUESTS_CA_BUNDLE ayarlar.
    VS Code gorevleri veya dogrudan `dbt deps` cagrilarinda degisken yoktur,
    hata tekrar eder.

COZUM
    sertifika_duzelt.py'nin urettigi certs\\kurumsal-ca-bundle.pem dosyasini
    (certifi 113 CA + Windows deposundan 90 ek CA = 203 CA) bu ortamdaki
    certifi\\cacert.pem uzerine yazar. Eski dosya cacert.pem.orig olarak yedeklenir.

KULLANIM
    .venv\\Scripts\\python.exe certifi_yamala.py
    dbt deps

NOT
    certifi paketi guncellenirse cacert.pem yeniden gelir; bu script'i
    tekrar calistirmak yeterlidir.
"""
from __future__ import annotations

import shutil
from pathlib import Path

import certifi

PROJE = Path(__file__).resolve().parent
BUNDLE = PROJE / "certs" / "kurumsal-ca-bundle.pem"
CACERT = Path(certifi.where())
YEDEK = CACERT.with_suffix(".pem.orig")


def main() -> int:
    print(f"certifi : {CACERT}")
    print(f"bundle  : {BUNDLE}")

    if not BUNDLE.exists():
        print("\n  HATA: sertifika paketi yok. Once su komutu calistir:")
        print("        .venv\\Scripts\\python.exe sertifika_duzelt.py")
        return 1

    bundle = BUNDLE.read_text(encoding="utf-8")
    once = CACERT.read_text(encoding="utf-8").count("BEGIN CERTIFICATE")
    print(f"  bundle icindeki CA sayisi   : {bundle.count('BEGIN CERTIFICATE')}")
    print(f"  cacert.pem CA sayisi (once) : {once}")

    if not YEDEK.exists():
        shutil.copy2(CACERT, YEDEK)
        print(f"  yedek olusturuldu           : {YEDEK}")
    else:
        print(f"  yedek zaten var             : {YEDEK}")

    CACERT.write_text(bundle.rstrip() + "\n", encoding="utf-8")
    print(f"  cacert.pem CA sayisi (sonra): {CACERT.read_text(encoding='utf-8').count('BEGIN CERTIFICATE')}")

    # Dogrulama: REQUESTS_CA_BUNDLE olmadan baglanabiliyor muyuz?
    print("\nDogrulama (verify parametresi YOK):")
    import requests

    for host in ("https://hub.getdbt.com/api/v1/index.json", "https://pypi.org/pypi/dbt-core/json"):
        try:
            yanit = requests.get(host, timeout=25)
            print(f"  {host.split('/')[2]:<16} -> HTTP {yanit.status_code}  (BAGLANTI BASARILI)")
        except Exception as hata:  # noqa: BLE001
            print(f"  {host.split('/')[2]:<16} -> BASARISIZ: {type(hata).__name__}: {str(hata)[:140]}")
            return 1

    print("\nArtik dogrudan calisir:  dbt deps")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
