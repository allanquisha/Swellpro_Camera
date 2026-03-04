# SharkX Camera USB Controller - Setup Instructions

## Requirements

Install the required Python packages:

```bash
pip install pyusb opencv-python
```

## Windows: USB Driver Setup (IMPORTANT!)

The camera uses a custom USB protocol, so you need to install the WinUSB driver:

### Option 1: Zadig (Easiest)
1. Download Zadig: https://zadig.akeo.ie/
2. Connect your camera via USB
3. Run Zadig as Administrator
4. Go to Options -> List All Devices
5. Select your camera (look for VID:04FC, PID:5380)
6. Select "WinUSB" as the driver
7. Click "Replace Driver" or "Install Driver"

### Option 2: Use libusb
Download and install: https://github.com/libusb/libusb/releases

## Linux: USB Permissions

Create a udev rule to allow access without root:

```bash
sudo nano /etc/udev/rules.d/99-sharkx-camera.rules
```

Add this line:
```
SUBSYSTEM=="usb", ATTR{idVendor}=="04fc", ATTR{idProduct}=="5380", MODE="0666"
```

Reload udev rules:
```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

## Usage

Run the script:

```bash
python usb_camera_controller.py
```

The script will:
1. Find the camera on USB
2. Get firmware version
3. Switch camera to PC Camera mode (webcam mode)
4. Try to open the video stream with OpenCV
5. Display live video (press 'q' to quit, 's' to save snapshot)

## Troubleshooting

### Camera not found
- Check USB cable is connected
- Verify camera is powered on
- Try different USB port
- On Windows, install WinUSB driver with Zadig

### Camera found but no video
- Camera might enumerate as a new video device
- Check Device Manager (Windows) or `ls /dev/video*` (Linux)
- Try opening with VLC: Media -> Open Capture Device
- Try Windows Camera app
- Camera might need time to initialize (wait 5-10 seconds)

### "Access Denied" or "Permission Error"
- Windows: Run as Administrator or install WinUSB driver
- Linux: Add udev rule (see above) or run with sudo

### OpenCV can't open camera
- Camera might be at a different index (script tries 0-4)
- Use VLC or other video software to test
- Check if another program is using the camera

## What the Script Does

Based on the USB_CAM5000.ini protocol specification:

1. **Connects** to camera using USB Vendor ID: 0x04fc, Product ID: 0x5380
2. **Sends vendor commands** to query firmware version
3. **Switches mode** to PC Camera mode (mode 4) using USB control transfer
4. **Attempts to stream** video using OpenCV

## Manual Testing

If the automated script doesn't work, try:

### VLC Media Player
1. Open VLC
2. Media -> Open Capture Device
3. Video device name: Select your camera
4. Play

### Windows Camera App
Just open the Windows Camera app - it should detect the camera

### FFmpeg
```bash
ffmpeg -list_devices true -f dshow -i dummy
ffmpeg -f dshow -i video="Camera Name" output.mp4
```

## Protocol Details

The camera supports these modes (from USB_CAM5000.ini):
- Mode 0: IDLE
- Mode 1: PREVIEW
- Mode 2: DSC (Still image)
- Mode 3: VIDEOCLIP
- **Mode 4: PC CAMERA** ← We use this!
- Mode 5: PLAYBACK  
- Mode 6: UPLOAD

The script uses USB Vendor Command 0x32 to change modes.
