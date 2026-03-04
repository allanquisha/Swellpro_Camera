# SharkX Camera Connection Guide

## Problem: WiFi Adapter doesn't support hosted networks

Your **Intel WiFi 6E AX211** adapter doesn't support the legacy "hosted network" feature. You need to use **Windows Mobile Hotspot** instead.

## Solution: Use Windows Mobile Hotspot (GUI Method - EASIEST)

### Step 1: Configure Mobile Hotspot

1. Press **Win + I** to open Windows Settings
2. Go to: **Network & Internet** → **Mobile hotspot**
3. Click **Edit** button (next to Network name and password)
4. Configure:
   - **Network name:** `SBC_DB7887`
   - **Network password:** `12345678`
   - **Network band:** Choose **2.4 GHz** (important - camera is 2.4GHz only)
5. Click **Save**
6. Toggle **Mobile hotspot** to **On**

### Step 2: Connect Camera

1. **Power on the drone camera**
2. Wait **30-60 seconds** for the camera to detect and connect to your hotspot
3. The camera will appear as a connected device in the Mobile Hotspot settings

### Step 3: Find Camera IP

Windows Mobile Hotspot typically assigns IPs like `192.168.137.X`:
- Your PC will be: `192.168.137.1`
- Camera will likely be: `192.168.137.2` (first device to connect)

**Check connected devices:**
```powershell
Get-NetNeighbor -AddressFamily IPv4 | Where-Object { $_.IPAddress -like '192.168.137.*' } | Select-Object IPAddress, LinkLayerAddress
```

Or run the Python scanner:
```powershell
python find_camera_ip.py
```

### Step 4: Open Stream in VLC

1. Open **VLC Media Player**
2. Go to: **Media** → **Open Network Stream** (or press **Ctrl+N**)
3. Enter one of these URLs:
   - `rtsp://192.168.137.2:554/stream`
   - `rtsp://192.168.137.3:554/stream`
   - `http://192.168.137.2:8080`
4. Click **Play**

## Alternative: PowerShell Script Method

If you prefer automation, run as Administrator:
```powershell
.\setup_mobile_hotspot.ps1
```

## Troubleshooting

### Camera won't connect
- Make sure camera is powered on and within range
- Verify Mobile Hotspot is using **2.4 GHz band** (camera doesn't support 5 GHz)
- Check the camera's debug log on USB drive D:\ for connection status
- Try rebooting the camera

### Can't find camera IP
- Check Windows Settings → Mobile hotspot → "Connected devices"
- Run: `arp -a | findstr "192.168.137"`
- Try common IPs: .2, .3, .4, .5

### VLC shows error
- Try different RTSP URLs:
  - `rtsp://192.168.137.X:554/stream`
  - `rtsp://192.168.137.X:554/h264`
  - `rtsp://192.168.137.X:8554/stream`
- Try HTTP: `http://192.168.137.X:8080`

### Wrong subnet issue
The camera's firmware expects `192.168.2.x` network, but Windows Mobile Hotspot uses `192.168.137.x` by default. This should still work because:
- Camera operates in **client mode** (DHCP)
- It will accept whatever IP the hotspot assigns
- The RTSP server will run on the assigned IP

If the camera refuses to connect, you may need to:
1. Change Windows hotspot subnet (advanced, requires registry edits)
2. Connect to the drone's remote controller WiFi instead (if available)

## Network Architecture

```
Your PC (192.168.137.1)
    ↓
Windows Mobile Hotspot "SBC_DB7887"
    ↓
Camera connects as client (192.168.137.X)
    ↓
RTSP stream: rtsp://192.168.137.X:554/stream
```

## Camera Specs (from firmware)
- **SSID:** SBC_DB7887
- **Password:** 12345678
- **Video:** H.264, 1280x720, 15fps, 1Mbps
- **Streaming:** RTSP server on port 554
- **Chipset:** iCatch SPCA6500
