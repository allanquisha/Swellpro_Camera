# Offline Camera Connection Guide

This guide works **completely offline** - you don't need internet or AI assistance.

## Quick Start

### Step 1: Connect to Drone WiFi
```powershell
.\connect_and_find_camera.ps1
```

This script will:
1. Connect to "swp-012525" WiFi network
2. Scan for camera IP addresses
3. Test RTSP streaming ports
4. Give you VLC-ready URLs

**Note:** Running this will disconnect your internet!

### Step 2: Open Stream in VLC

1. Open **VLC Media Player**
2. Press **Ctrl + N** (or Media → Open Network Stream)
3. Paste one of the URLs from the script output:
   - `rtsp://192.168.X.X:554/stream`
   - `rtsp://192.168.X.X:554/h264`
   - `http://192.168.X.X:8080`
4. Click **Play**

### Step 3: Reconnect to Internet (When Done)
```powershell
netsh wlan disconnect
netsh wlan connect name="Giron"
```

## Manual Method (If Script Fails)

### Connect Manually
1. Click WiFi icon in system tray
2. Select **"swp-012525"**
3. Enter password: **12345678**
4. Wait 30 seconds for camera to appear on network

### Find Camera IP
```powershell
# Get your IP
ipconfig

# Your IP will be something like 192.168.X.Y
# The camera will be on the same 192.168.X.0 subnet

# Scan for devices
1..254 | ForEach-Object { 
    $ip = "192.168.X.$_"
    if (Test-Connection $ip -Count 1 -Quiet) { 
        Write-Host "Found: $ip" 
    }
}
```

Replace `192.168.X` with your actual subnet from ipconfig.

### Common Camera IPs to Try
- `rtsp://192.168.1.1:554/stream`
- `rtsp://192.168.1.2:554/stream`
- `rtsp://192.168.1.100:554/stream`
- `rtsp://192.168.43.1:554/stream` (common hotspot IP)

### Test RTSP Port
```powershell
Test-NetConnection -ComputerName 192.168.X.X -Port 554
```

If `TcpTestSucceeded: True`, RTSP is available at that IP.

## Troubleshooting

### Camera not found
**Check:**
1. Is drone remote powered ON?
2. Is camera powered ON? (check for LED indicators)
3. Did you wait 30+ seconds after power-on?
4. Is WiFi connected to "swp-012525"?

**Test:**
```powershell
# Check WiFi connection
netsh wlan show interfaces

# Should show: SSID: swp-012525
# Should show: State: connected
```

### VLC shows error
**Try different URLs:**
- Change `/stream` to `/h264`
- Change port 554 to 8554
- Try HTTP: `http://IP:8080`
- Try with credentials: `rtsp://admin:admin@IP:554/stream`

**VLC Settings:**
1. Tools → Preferences
2. Show settings: **All**
3. Input / Codecs → Network caching: **1000ms** or higher
4. Input / Codecs → Live555 stream transport: **TCP**

### Wrong subnet
If camera expects 192.168.2.X but you're on 192.168.1.X:

**Option A:** Check router/gateway IP
```powershell
Get-NetRoute -DestinationPrefix "0.0.0.0/0" | Select-Object NextHop
```
The NextHop is usually the camera's range.

**Option B:** Camera might be at gateway:
```powershell
# If your IP is 192.168.1.100
# Try 192.168.1.1 (gateway)
```

## Alternative: USB Webcam Mode

If WiFi doesn't work, try USB webcam mode:

1. **Download Zadig:** https://zadig.akeo.ie/
2. **Run Zadig** (as Administrator)
3. **Select device:** Find camera (VID:04FC PID:5380)
4. **Select driver:** WinUSB
5. **Click:** Replace Driver
6. **Run:**
   ```powershell
   python usb_camera_controller.py
   ```

## Camera Specifications

From firmware analysis:
- **Model:** iCatch SPCA6500 (GC3-S)
- **Video:** H.264, 1280x720, 15fps, 1Mbps
- **Protocols:** RTSP (port 554), HTTP (port 8080)
- **WiFi:** 2.4GHz only (not 5GHz compatible)
- **Expected SSID:** SBC_DB7887 (from logs)
- **Actual SSID:** swp-012525 (your remote)

## File Locations

- **Results:** `camera_discovery_results.txt`
- **USB Debug Log:** `D:\DBGLOG.TXT` (when camera connected via USB)
- **Automated Script:** `connect_and_find_camera.ps1`
- **This Guide:** `OFFLINE_GUIDE.md`

## Quick Command Reference

```powershell
# Connect to drone WiFi
netsh wlan connect name="swp-012525"

# Disconnect WiFi
netsh wlan disconnect

# Show current connection
netsh wlan show interfaces

# Find your IP
ipconfig | Select-String "IPv4"

# Test RTSP port
Test-NetConnection -ComputerName 192.168.X.X -Port 554

# Ping sweep (find devices)
1..254 | % { Test-Connection -Count 1 -Quiet 192.168.X.$_ }

# Open VLC with stream
vlc rtsp://192.168.X.X:554/stream
```

## Expected Workflow

1. **Power ON** drone remote → wait for boot (30 sec)
2. **Power ON** camera → wait for WiFi connection (30 sec)
3. **Connect PC** to "swp-012525" WiFi
4. **Run script** `connect_and_find_camera.ps1`
5. **Copy URL** from results
6. **Open VLC** → Ctrl+N → Paste URL → Play
7. **View stream** 🎥

## Success Indicators

You'll know it's working when:
- ✅ WiFi connected to swp-012525
- ✅ Script finds IP with port 554 open
- ✅ VLC shows video feed
- ✅ Frame counter increases in VLC stats (Tools → Codec Information)

## Still stuck?

Check camera USB drive (D:\) for debug logs:
```powershell
Get-Content D:\DBGLOG.TXT | Select-String "wifi|rtsp|ssid|192.168"
```

Look for:
- WiFi SSID it's trying to connect to
- IP address it obtained
- RTSP server status
