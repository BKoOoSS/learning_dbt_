@echo off
REM ---------------------------------------------------------------------------
REM  _build_all.cmd - kurulumun dogrulama scripti
REM
REM  Bu dosya projeyi teslim etmeden once calistirildi ve her seyin
REM  calistigini kanitladi. Sen de istedigin zaman tekrar calistirabilirsin.
REM
REM  Cikti: _build.log
REM ---------------------------------------------------------------------------
cd /d "%~dp0"
set DBT_PROFILES_DIR=%CD%
set PYTHONIOENCODING=utf-8
set PYTHONUTF8=1

REM Kurumsal ag TLS denetimi icin (sertifika_duzelt.py ile uretilir)
if exist "certs\kurumsal-ca-bundle.pem" (
    set REQUESTS_CA_BUNDLE=%CD%\certs\kurumsal-ca-bundle.pem
    set PIP_CERT=%CD%\certs\kurumsal-ca-bundle.pem
)

echo ==== DEPS ==== > _build.log 2>&1
".venv\Scripts\dbt.exe" deps >> _build.log 2>&1
echo DEPS_EXIT=%ERRORLEVEL% >> _build.log

echo ==== BUILD ==== >> _build.log 2>&1
".venv\Scripts\dbt.exe" build >> _build.log 2>&1
echo BUILD_EXIT=%ERRORLEVEL% >> _build.log

echo ==== DOCS ==== >> _build.log 2>&1
".venv\Scripts\dbt.exe" docs generate >> _build.log 2>&1
echo DOCS_EXIT=%ERRORLEVEL% >> _build.log

echo ==== SORGU ==== >> _build.log 2>&1
".venv\Scripts\python.exe" sorgula.py >> _build.log 2>&1
echo SORGU_EXIT=%ERRORLEVEL% >> _build.log

echo ==== DONE ==== >> _build.log 2>&1
echo Bitti. Sonuclar _build.log dosyasinda.



