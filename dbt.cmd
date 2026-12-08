@echo off
REM ---------------------------------------------------------------------------
REM  dbt.cmd - dbt komutlarini dogru ortamla calistiran kisayol
REM
REM  Kullanim:
REM      dbt.cmd run
REM      dbt.cmd build
REM      dbt.cmd test --select fact_orders
REM      dbt.cmd deps
REM
REM  Ne yapar:
REM    1) DBT_PROFILES_DIR'i proje kokune ayarlar (profiles.yml burada)
REM    2) UTF-8 cikti zorlar (Turkce karakterler bozulmasin)
REM    3) Kurumsal agda TLS hatasi cikmasin diye REQUESTS_CA_BUNDLE'i
REM       certs\kurumsal-ca-bundle.pem dosyasina yonlendirir
REM    4) Tum argumanlari oldugu gibi dbt'ye iletir
REM ---------------------------------------------------------------------------
cd /d "%~dp0"
set DBT_PROFILES_DIR=%CD%
set PYTHONIOENCODING=utf-8
set PYTHONUTF8=1

if exist "certs\kurumsal-ca-bundle.pem" (
    set REQUESTS_CA_BUNDLE=%CD%\certs\kurumsal-ca-bundle.pem
    set PIP_CERT=%CD%\certs\kurumsal-ca-bundle.pem
)

".venv\Scripts\dbt.exe" %*


