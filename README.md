# SharkX Drone Camera Access Tools

Complete toolkit for accessing video feed from SharkX drone cameras (GC1-S, GC2-S, GC3-S, GC3-T) without the official mobile app or 5.8GHz receiver.

## 🎯 Project Goal

Access live camera feed from SharkX drone cameras using:
- WiFi RTSP streaming
- USB webcam mode
- Network scanning and discovery

## 📦 What's Included

### Python Scripts
- **`usb_camera_controller.py`** - Control camera via USB, enable PC Camera mode
- **`camera_finder.py`** - Discover cameras on USB and network
- **`find_camera_ip.py`** - Network scanner for RTSP/HTTP streaming ports
- **`change_camera_wifi.py`** - Attempt to change camera WiFi settings (experimental)

### PowerShell Scripts
- **`scan_network_for_camera.ps1`** - Scan network for camera RTSP streams
- **`connect_and_find_camera.ps1`** - Auto-connect to drone WiFi and find camera
- **`setup_mobile_hotspot.ps1`** - Configure Windows Mobile Hotspot for camera

### Batch Files
- **`setup_camera_hotspot.bat`** - Legacy hotspot setup (requires hosted network support)
- **`stop_camera_hotspot.bat`** - Stop WiFi hotspot
- **`reconnect_to_internet.bat`** - Quick reconnect to home WiFi

### Documentation
- **`VLC_STREAMING_GUIDE.md`** - Complete VLC streaming guide  
- **`USB_CAMERA_README.md`** - USB webcam mode setup
- **`REVERSE_ENGINEERING_GUIDE.md`** - Firmware analysis guide
- **`CAMERA_CONNECTION_GUIDE.md`** - WiFi connection troubleshooting
- **`OFFLINE_GUIDE.md`** - Complete offline workflow (no internet needed)
- **`ZADIG_SETUP_GUIDE.txt`** - WinUSB driver installation guide

## 🚀 Quick Start

### Method 1: WiFi RTSP Streaming (Recommended)

**If camera WiFi matches your network:**

1. Connect to drone remote's WiFi network
2. Run the scanner:
   ```powershell
   .\scan_network_for_camera.ps1
   ```
3. Open stream in VLC:
   ```
   rtsp://192.168.X.X:554/stream
   ```

**If camera WiFi doesn't match (camera expects "SBC_DB7887"):**

1. Create Windows Mobile Hotspot:
   - **Win + I** → **Network & Internet** → **Mobile hotspot**
   - Network name: `SBC_DB7887`
   - Password: `12345678`
   - Band: 2.4 GHz
   - Toggle **On**

2. Power on camera, wait 60 seconds

3. Find camera IP in "Connected devices"

4. Open in VLC: `rtsp://192.168.137.2:554/stream`

### Method 2: USB Webcam Mode

1. **Install WinUSB driver** (see `ZADIG_SETUP_GUIDE.txt`)
   - Download Zadig: https://zadig.akeo.ie/
   - Select camera (VID:04FC, PID:5380)
   - Install WinUSB driver

2. **Run USB controller:**
   ```powershell
   pip install pyusb opencv-python
   python usb_camera_controller.py
   ```

3. **Open camera:**
   - VLC: Media → Open Capture Device
   - Windows Camera app
   - Any webcam software

## 📋 Requirements

### Hardware
- SharkX drone camera (GC1-S, GC2-S, GC3-S, or GC3-T)
- USB cable (for USB mode)
- WiFi capability (for network streaming)

### Software
- **Python 3.7+** (for Python scripts)
- **VLC Media Player** (for viewing streams)
- **Zadig** (for USB webcam mode driver)

### Python Packages
```bash
pip install pyusb opencv-python
```

## 🔧 Camera Specifications

**Model:** iCatch SPCA6500 (GC3-S)  
**Firmware:** V1.2.9-3  
**USB:** VID:04FC, PID:5380  
**Video:** H.264, 1280×720, 15fps, 1Mbps  
**Streaming:** RTSP (port 554), HTTP (port 8080)  
**WiFi:** 2.4GHz only (client mode)  
**Default SSID:** SBC_DB7887  
**Default Password:** 12345678  

## 🎥 Streaming Protocols

### RTSP (Real-Time Streaming Protocol)
```
rtsp://CAMERA_IP:554/stream
rtsp://CAMERA_IP:554/h264
```

### HTTP
```
http://CAMERA_IP:8080
http://CAMERA_IP:80
```

### USB Webcam
Camera appears as standard UVC device after driver installation.

## 📡 Network Configuration

### Camera Network Modes
- **Client Mode:** Camera joins existing WiFi network
- **Expected Network:** 192.168.2.x or 192.168.137.x
- **DHCP:** Camera obtains IP automatically

### Common Network Configurations

| Scenario | Network | Camera IP | Method |
|----------|---------|-----------|--------|
| Drone Remote WiFi | 192.168.2.x | 192.168.2.X | Connect to remote's WiFi |
| PC Mobile Hotspot | 192.168.137.x | 192.168.137.2+ | Create SBC_DB7887 hotspot |
| Direct USB | N/A | N/A | USB webcam mode |

## 🛠️ Troubleshooting

### Camera not found on network
- ✓ Power on camera and wait 60+ seconds
- ✓ Check camera is connected to correct WiFi (LED indicators)
- ✓ Verify camera SSID matches network SSID
- ✓ Check USB debug log: `Get-Content D:\DBGLOG.TXT`

### RTSP stream won't play in VLC
- ✓ Try different URLs: `/stream`, `/h264`, `:8554`
- ✓ VLC Settings: Network caching 1000ms+
- ✓ Use TCP transport: Tools → Preferences → Input/Codecs
- ✓ Check firewall isn't blocking RTSP

### USB camera not detected
- ✓ Install WinUSB driver via Zadig
- ✓ Check Device Manager for camera device
- ✓ Try different USB port
- ✓ Install pyusb: `pip install pyusb`

### "No backend available" error
- ✓ Install WinUSB driver via Zadig
- ✓ Camera needs to be in correct USB mode
- ✓ Run as Administrator

## 📁 Firmware Analysis

The `Firmware Upgrade` folder contains:
- Official firmware update tools
- Camera firmware binaries (V1.2.9)
- USB protocol specification (`USB_CAM5000.ini`)
- Image transmission firmware (2.4G/5.8G)
- Flight controller firmware
- Remote control firmware

See `REVERSE_ENGINEERING_GUIDE.md` for detailed analysis.

## 🔒 WiFi Settings

Camera WiFi settings stored in internal firmware:
- Location: `B:\UDF\UDF.BIN` (not accessible via USB)
- Format: Binary configuration file
- SSID: Read from `D:\DBGLOG.TXT` debug log
- Modification: Requires official app or custom USB commands

## 🎯 Known Issues

1. **Intel WiFi 6/6E adapters** don't support legacy hosted network mode
   - Solution: Use Windows Mobile Hotspot instead

2. **Camera SSID mismatch** - Camera expects "SBC_DB7887" but remote broadcasts different SSID
   - Solution: Create PC hotspot with camera's expected SSID

3. **USB mass storage vs. webcam mode** - Camera can't do both simultaneously
   - Solution: Install WinUSB driver to use webcam mode (loses D:\ access)

## 📝 Command Reference

### Network Scanning
```powershell
# Find all devices on network
.\scan_network_for_camera.ps1

# Quick RTSP port test
Test-NetConnection -ComputerName 192.168.2.X -Port 554

# Find connected devices
Get-NetNeighbor -AddressFamily IPv4 | Where-Object { $_.IPAddress -like '192.168.2.*' }
```

### WiFi Management
```powershell
# Show current WiFi
netsh wlan show interfaces

# Connect to network
netsh wlan connect name="SSID"

# Disconnect
netsh wlan disconnect
```

### USB Camera Control
```powershell
# Install dependencies
pip install pyusb opencv-python

# Run controller
python usb_camera_controller.py

# Check USB devices
Get-PnpDevice | Where-Object { $_.FriendlyName -like '*camera*' }
```

## 🤝 Contributing

This project was created through reverse engineering and experimentation with SharkX drone camera firmware. Contributions welcome!

## ⚠️ Disclaimer

This toolkit is for educational and legitimate use with your own SharkX drone equipment. Not affiliated with or endorsed by SharkX manufacturer. Use at your own risk.

## 📄 License

MIT License - See individual scripts for details

## 🔗 Resources

- **Zadig USB Driver Tool:** https://zadig.akeo.ie/
- **VLC Media Player:** https://www.videolan.org/vlc/
- **PyUSB Documentation:** https://github.com/pyusb/pyusb
- **RTSP Protocol:** RFC 2326

## 👤 Author

Created during collaborative debugging session on March 4, 2026 to access SharkX GC3-S camera feed without official mobile app.

---

**Last Updated:** March 4, 2026  
**Firmware Version:** GC3-S V1.2.9-3 (April 2022)  
**Status:** Fully functional WiFi and USB access methods
