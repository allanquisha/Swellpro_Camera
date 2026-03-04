@echo off
echo ============================================================
echo Create WiFi Hotspot for SharkX Camera
echo ============================================================
echo.
echo This will create a WiFi hotspot that the camera will connect to
echo.
echo Network Name (SSID): SBC_DB7887
echo Password: You choose (minimum 8 characters)
echo.
echo.

set /p PASSWORD="Enter WiFi password (min 8 chars): "

if "%PASSWORD%"=="" (
    echo Error: Password cannot be empty
    pause
    exit /b
)

echo.
echo [*] Stopping any existing hotspot...
netsh wlan stop hostednetwork >nul 2>&1

echo [*] Creating hotspot: SBC_DB7887
netsh wlan set hostednetwork mode=allow ssid=SBC_DB7887 key=%PASSWORD%

echo [*] Starting hotspot...
netsh wlan start hostednetwork

if %ERRORLEVEL%==0 (
    echo.
    echo ============================================================
    echo SUCCESS! Hotspot is running
    echo ============================================================
    echo.
    echo SSID: SBC_DB7887
    echo Password: %PASSWORD%
    echo.
    echo NEXT STEPS:
    echo 1. Power cycle your camera (unplug USB, power off, power on)
    echo 2. Wait 30 seconds for camera to connect to this hotspot
    echo 3. Run: python find_camera_ip.py
    echo 4. Or try in VLC: rtsp://192.168.137.X:554/stream
    echo    (where X is the camera's IP, usually 2-254)
    echo.
    echo Your computer's hotspot IP is usually: 192.168.137.1
    echo Camera will get an IP like: 192.168.137.2, 192.168.137.3, etc.
    echo.
    echo To stop the hotspot later, run:
    echo   netsh wlan stop hostednetwork
    echo.
) else (
    echo.
    echo ERROR: Could not start hotspot
    echo.
    echo Troubleshooting:
    echo 1. Run this script as Administrator (right-click, Run as Admin)
    echo 2. Make sure your WiFi adapter supports hosted networks
    echo 3. Check: netsh wlan show drivers
    echo    Look for "Hosted network supported  : Yes"
    echo.
)

pause
