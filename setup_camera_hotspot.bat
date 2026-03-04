@echo off
REM Setup WiFi Hotspot for SharkX Camera
REM Right-click and select "Run as Administrator"

echo ========================================
echo SharkX Camera WiFi Hotspot Setup
echo ========================================
echo.
echo Camera WiFi Settings:
echo   SSID: SBC_DB7887
echo   Password: 12345678
echo   Network: 192.168.2.x
echo.

REM Configure the hosted network
echo [1/4] Configuring hosted network...
netsh wlan set hostednetwork mode=allow ssid=SBC_DB7887 key=12345678
if %errorlevel% neq 0 (
    echo ERROR: Failed to configure hosted network
    echo Make sure you ran this script as Administrator!
    pause
    exit /b 1
)

echo [2/4] Starting hosted network...
netsh wlan start hostednetwork
if %errorlevel% neq 0 (
    echo ERROR: Failed to start hosted network
    echo.
    echo Troubleshooting:
    echo   1. Check if your WiFi adapter supports hosted networks
    echo   2. Make sure WiFi is enabled
    echo   3. Run: netsh wlan show drivers
    echo      Look for "Hosted network supported: Yes"
    pause
    exit /b 1
)

echo [3/4] Waiting for network adapter to initialize...
timeout /t 3 /nobreak >nul

echo [4/4] Configuring IP address...
REM Find the hosted network adapter name
for /f "tokens=1,* delims=:" %%a in ('netsh interface show interface ^| findstr /i "Local Area Connection"') do (
    set "adapter=%%b"
    set "adapter=!adapter:~1!"
)

REM Set IP address to 192.168.2.1 to match camera's expected network
netsh interface ip set address name="Local Area Connection* 3" static 192.168.2.1 255.255.255.0

echo.
echo ========================================
echo Hotspot Setup Complete!
echo ========================================
echo.
echo Network Details:
echo   SSID: SBC_DB7887
echo   Password: 12345678
echo   Your IP: 192.168.2.1
echo   Network: 192.168.2.0/24
echo.
echo Next Steps:
echo   1. Power on the drone camera
echo   2. Wait 30-60 seconds for camera to connect
echo   3. Run: python find_camera_ip.py
echo   4. Or try: rtsp://192.168.2.100:554/stream in VLC
echo.

pause
