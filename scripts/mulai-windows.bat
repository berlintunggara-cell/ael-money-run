@echo off
rem Menyiapkan dan menjalankan sinkron Rojo di komputer panitia (Windows).
rem Klik dua kali berkas ini, atau jalankan dari folder repositori.
cd /d "%~dp0.."
echo [1/4] Mengambil kode terbaru...
git pull || goto :gagal
echo [2/4] Memasang alat (Rojo, Lune)...
rokit install || goto :gagal
echo [3/4] Menjalankan tes logika...
lune run tests/run || goto :gagal
echo.
echo [4/4] Rojo berjalan. Di Studio, tekan Connect pada plugin Rojo.
echo Biarkan jendela ini terbuka selama bekerja. Tutup untuk berhenti.
rojo serve
goto :eof
:gagal
echo.
echo Gagal. Lihat pesan di atas.
pause
