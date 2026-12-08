"""dbt komutlarini calistirip ciktiyi dosyaya yazan yardimci.

Kullanim:
    python run_dbt.py seed
    python run_dbt.py run
    python run_dbt.py test
    python run_dbt.py build --full-refresh
    (tum argumanlar oldugu gibi dbt'ye iletilir)

Cikti hem ekrana hem _last_dbt_output.txt dosyasina yazilir.
"""
import os
import subprocess
import sys
from pathlib import Path

PROJE_KOKU = Path(__file__).resolve().parent
DBT_EXE = PROJE_KOKU / ".venv" / "Scripts" / "dbt.exe"
CIKTI_DOSYASI = PROJE_KOKU / "_last_dbt_output.txt"


def main() -> int:
    if not DBT_EXE.exists():
        print(f"HATA: dbt bulunamadi: {DBT_EXE}")
        print("Once sanal ortami kur:  uv venv --python 3.12 .venv")
        print("Sonra:                  uv pip install --system-certs --python .venv\\Scripts\\python.exe dbt-duckdb")
        return 1

    env = os.environ.copy()
    # profiles.yml proje kokunde duruyor, dbt'nin oraya bakmasini soyluyoruz.
    env["DBT_PROFILES_DIR"] = str(PROJE_KOKU)

    komut = [str(DBT_EXE), *sys.argv[1:]]
    print(f">>> {' '.join(komut)}\n")

    sonuc = subprocess.run(
        komut,
        cwd=PROJE_KOKU,
        env=env,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )

    cikti = (sonuc.stdout or "") + (sonuc.stderr or "")
    print(cikti)
    CIKTI_DOSYASI.write_text(cikti, encoding="utf-8")
    print(f"\n[exit code: {sonuc.returncode}] -> {CIKTI_DOSYASI.name} dosyasina yazildi")
    return sonuc.returncode


if __name__ == "__main__":
    raise SystemExit(main())
