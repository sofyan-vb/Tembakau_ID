@echo off
set "PHP82=C:\Users\ASUS\AppData\Local\Microsoft\WinGet\Packages\PHP.PHP.8.2_Microsoft.Winget.Source_8wekyb3d8bbwe\php.exe"
if not exist "%PHP82%" (
  echo [ERROR] PHP 8.2 tidak ditemukan di %PHP82%
  pause
  exit /b 1
)
cd /d "%~dp0"
echo Menjalankan Laravel API TembakauID dengan PHP 8.2 di 0.0.0.0:8000 ...
"%PHP82%" -v
"%PHP82%" artisan serve --host=0.0.0.0 --port=8000
