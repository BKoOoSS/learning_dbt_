"""Kurumsal TLS denetimi (MITM) icin sertifika paketi olusturur.

SORUN
    Sirket bilgisayarlarinda DLP / guvenlik cihazi TLS trafigini cozer
    (TLS inspection) ve sertifikalari kendi CA'si ile yeniden imzalar.
    Ornek bu makinede: 'CRYPTTECH VATOS DLP CA 3'

    Python'un ssl modulu Windows sertifika deposunu kullanir -> sirket CA'sini
    tanir, baglanti KURULUR.
    Ama requests / pip / dbt 'certifi' paketindeki gomulu listeyi kullanir ->
    sirket CA'si o listede YOK, baglanti 'CERTIFICATE_VERIFY_FAILED' ile d user.

COZUM
    Windows sertifika deposundaki tum kok CA'lari certifi listesine ekleyip
    tek bir .pem dosyasi uretir. requests/pip/dbt bu dosyayi kullanir.

KULLANIM
    .venv\\Scripts\\python.exe sertifika_duzelt.py

    Sonra (ayni terminalde):
        $env:REQUESTS_CA_BUNDLE = "<uretilen dosya>"
        $env:PIP_CERT = "<uretilen dosya>"
        dbt deps
"""
from __future__ import annotations

import ssl
import sys
from pathlib import Path

PROJE_KOKU = Path(__file__).resolve().parent
CIKTI_KLASORU = PROJE_KOKU / "certs"
CIKTI_DOSYASI = CIKTI_KLASORU / "kurumsal-ca-bundle.pem"


def certifi_icerigi() -> tuple[str, int]:
    """certifi paketinin gomulu CA listesini dondurur."""
    import certifi

    with open(certifi.where(), encoding="utf-8") as dosya:
        icerik = dosya.read()
    return icerik, icerik.count("BEGIN CERTIFICATE")


def windows_deposu(store_adi: str) -> list[str]:
    """Windows sertifika deposundaki sertifikalari PEM olarak dondurur.

    ssl.enum_certificates yalnizca Windows'ta vardir.
    Donen her ogenin ilk elemani DER (binary) sertifikadir.
    """
    if not hasattr(ssl, "enum_certificates"):
        return []

    pem_listesi: list[str] = []
    try:
        kayitlar = ssl.enum_certificates(store_adi)
    except Exception:  # noqa: BLE001 - depo yoksa / erisim yoksa sessiz gec
        return []

    for der, kodlama, _guven in kayitlar:
        if kodlama != "x509_asn":
            continue
        try:
            pem_listesi.append(ssl.DER_cert_to_PEM_cert(der))
        except Exception:  # noqa: BLE001
            continue
    return pem_listesi


def main() -> int:
    print("Kurumsal CA paketi olusturuluyor...\n")

    temel, certifi_sayisi = certifi_icerigi()
    print(f"  certifi gomulu CA sayisi        : {certifi_sayisi}")

    parcalar = [temel.rstrip(), ""]
    eklenen = 0
    gorulen: set[str] = set()

    for depo in ("ROOT", "CA"):
        sertifikalar = windows_deposu(depo)
        print(f"  Windows '{depo}' deposunda      : {len(sertifikalar)} sertifika")
        for pem in sertifikalar:
            govde = "".join(satir for satir in pem.splitlines() if "-----" not in satir)
            if govde in gorulen:
                continue
            gorulen.add(govde)
            parcalar.append(pem.strip())
            eklenen += 1

    if eklenen == 0:
        print("\n  UYARI: Windows deposundan sertifika okunamadi.")
        return 1

    CIKTI_KLASORU.mkdir(exist_ok=True)
    CIKTI_DOSYASI.write_text("\n".join(parcalar) + "\n", encoding="utf-8")

    toplam = certifi_sayisi + eklenen
    print(f"\n  Eklenen Windows sertifikasi     : {eklenen}")
    print(f"  Toplam CA sayisi                : {toplam}")
    print(f"\n  Yazildi: {CIKTI_DOSYASI}")

    # Hemen dogrula
    print("\nDogrulama:")
    import requests

    try:
        yanit = requests.get(
            "https://pypi.org",
            timeout=20,
            verify=str(CIKTI_DOSYASI),
        )
        print(f"  pypi.org -> HTTP {yanit.status_code}  (BAGLANTI BASARILI)")
    except Exception as hata:  # noqa: BLE001
        print(f"  pypi.org -> BASARISIZ: {type(hata).__name__}: {str(hata)[:160]}")
        return 1

    print("\n" + "=" * 70)
    print("SIMDI SU IKI SATIRI CALISTIR (ayni PowerShell penceresinde):")
    print("=" * 70)
    print(f'  $env:REQUESTS_CA_BUNDLE = "{CIKTI_DOSYASI}"')
    print(f'  $env:PIP_CERT = "{CIKTI_DOSYASI}"')
    print("\nSonra istedigin gibi:")
    print("  dbt deps")
    print("=" * 70)
    return 0


if __name__ == "__main__":
    print(f"Python: {sys.version.split()[0]}")
    raise SystemExit(main())
