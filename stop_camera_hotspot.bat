@echo off
REM Stop WiFi Hotspot
REM Right-click and select "Run as Administrator"

echo Stopping WiFi hotspot...
netsh wlan stop hostednetwork

if %errorlevel% equ 0 (
    echo Hotspot stopped successfully!
) else (
    echo Failed to stop hotspot (it may not be running)
)

pause
