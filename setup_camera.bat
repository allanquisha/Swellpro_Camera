@echo off
echo ============================================================
echo SharkX Camera USB Setup (Windows)
echo ============================================================
echo.
echo This script will help you set up USB access to your camera
echo.
echo STEP 1: Install USB Driver
echo ============================================================
echo.
echo You need to install the WinUSB driver for the camera using Zadig:
echo.
echo 1. Download Zadig from: https://zadig.akeo.ie/
echo 2. Connect your SharkX camera via USB
echo 3. Run Zadig as Administrator
echo 4. Click "Options" -^> "List All Devices"
echo 5. Find device with VID:04FC PID:5380 (may show as "USB Camera" or unknown)
echo 6. Select "WinUSB" in the driver dropdown
echo 7. Click "Replace Driver" or "Install Driver"
echo 8. Wait for installation to complete
echo.
echo Press any key once you've completed the Zadig driver installation...
pause >nul

echo.
echo ============================================================
echo STEP 2: Test Camera Connection
echo ============================================================
echo.
echo Running camera detection script...
echo.

python usb_camera_controller.py

echo.
echo ============================================================
echo Setup Complete
echo ============================================================
echo.
echo If the camera wasn't found:
echo - Make sure camera is powered on and connected
echo - Verify Zadig driver installation was successful
echo - Try unplugging and replugging USB cable
echo - Check Device Manager for any errors
echo.
echo If camera was found but video doesn't work:
echo - Try Windows Camera app
echo - Try VLC: Media -^> Open Capture Device
echo - Camera may need additional initialization time
echo.
pause
