@echo off
REM Quick script to reconnect to your normal WiFi

echo Disconnecting from drone network...
netsh wlan disconnect

timeout /t 2 /nobreak >nul

echo Connecting to your network (Giron)...
netsh wlan connect name="Giron"

timeout /t 3 /nobreak >nul

echo.
echo Checking connection...
netsh wlan show interfaces | findstr "SSID State"

echo.
pause
