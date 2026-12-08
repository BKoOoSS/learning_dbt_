"""Kurumsal ag / SSL sertifika teshis araci.

Calistir:  .venv\Scripts\python.exe ssl_teshis.py
"""
import socket
import ssl
import sys

HEDEFLER = [("pypi.org", 443), ("hub.getdbt.com", 443)]


def sertifika_zinciri(host: str, port: int) -> None:
    print(f"\n=== {host}:{port} ===")

    # 1) Sertifikayi HANGI kurum imzalamis? (MITM proxy var mi?)
    try:
        ctx = ssl.create_default_context()
        with socket.create_connection((host, port), timeout=10) as sock:
            with ctx.wrap_socket(sock, server_hostname=host) as tsock:
                der = tsock.getpeercert(binary_form=True)
        print("  TLS baglantisi: OK")
        if der:
            import hashlib

            print(f"  Sertifika SHA256: {hashlib.sha256(der).hexdigest()[:32]}...")
    except Exception as hata:  # noqa: BLE001
        print(f"  TLS baglantisi: BASARISIZ - {type(hata).__name__}: {hata}")
        return

    # 2) Sertifikayi kim imzalamis?
    try:
        ctx = ssl.create_default_context()
        with socket.create_connection((host, port), timeout=10) as sock:
            with ctx.wrap_socket(sock, server_hostname=host) as tsock:
                cert = tsock.getpeercert()
        if cert:
            print(f"  Konu (Subject)  : {dict(x[0] for x in cert['subject']).get('commonName')}")
            print(f"  Isim (issuer)   : {dict(x[0] for x in cert['issuer']).get('commonName')}")
            print(f"  Isim (org)      : {dict(x[0] for x in cert['issuer']).get('organizationName')}")
    except Exception as hata:  # noqa: BLE001
        print(f"  Sertifika bilgisi alinamadi: {hata}")


def depo_karesimi() -> None:
    print("\n=== SERTIFIKA DEPOLARI ===")

    # a) Python ssl -> Windows cert store
    try:
        ctx = ssl.create_default_context()
        print(f"  Python ssl (Windows store): {len(ctx.get_ca_certs())} CA")
    except Exception as hata:  # noqa: BLE001
        print(f"  Python ssl: HATA - {hata}")

    # b) certifi -> requests / dbt deps bunu kullanir
    try:
        import certifi

        yol = certifi.where()
        with open(yol, encoding="utf-8") as dosya:
            icerik = dosya.read()
        print(f"  certifi bundle: {yol}")
        print(f"  certifi icindeki sertifika sayisi: {icerik.count('BEGIN CERTIFICATE')}")
    except Exception as hata:  # noqa: BLE001
        print(f"  certifi: HATA - {hata}")

    # c) requests -> gercekte hangi deposu kullaniyor?
    try:
        import requests

        print(f"  requests surumu: {requests.__version__}")
        print(f"  requests dogrulama dosyasi: {requests.certs.where()}")
    except Exception as hata:  # noqa: BLE001
        print(f"  requests: HATA - {hata}")


def requests_testi(host: str) -> None:
    print(f"\n=== requests ile {host} ===")
    try:
        import requests

        yanit = requests.get(f"https://{host}", timeout=15)
        print(f"  OK - HTTP {yanit.status_code}")
    except Exception as hata:  # noqa: BLE001
        print(f"  BASARISIZ - {type(hata).__name__}: {str(hata)[:200]}")


def main() -> int:
    print(f"Python: {sys.version.split()[0]}")
    for host, port in HEDEFLER:
        sertifika_zinciri(host, port)
    depo_karesimi()
    for host, _ in HEDEFLER:
        requests_testi(host)
    print("\n=== YORUM ===")
    print("  Issuer 'commonName' sirket adi ise (Zscaler/Forcepoint/Palo Alto/...):")
    print("  ag trafigi cozuluyor (TLS inspection) ve dbt/requests bunu dogrulayamiyor.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
