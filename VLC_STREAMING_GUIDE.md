# SharkX Camera - VLC Network Streaming Guide

## Quick Start

### Step 1: Find Camera IP Address

Run the network scanner:
```bash
python find_camera_ip.py
```

This will scan for cameras on common IP addresses and ports.

### Step 2: Connect in VLC

Once you have the IP address, try these methods:

#### **Method 1: VLC GUI**
1. Open VLC Media Player
2. **Media → Open Network Stream** (or press `Ctrl+N`)
3. Enter one of the URLs below
4. Click **Play**

#### **Method 2: VLC Command Line**
```bash
vlc rtsp://192.168.42.1:554/stream
```

---

## Common Camera URLs to Try

### If camera IP is **192.168.42.1** (most common):

**RTSP Streams (Port 554):**
```
rtsp://192.168.42.1:554/
rtsp://192.168.42.1:554/live
rtsp://192.168.42.1:554/stream
rtsp://192.168.42.1:554/video
rtsp://192.168.42.1:554/h264
rtsp://192.168.42.1:554/stream1
rtsp://192.168.42.1:554/av_stream
```

**HTTP Streams (Port 80/8080):**
```
http://192.168.42.1/video
http://192.168.42.1/stream
http://192.168.42.1/video.mjpg
http://192.168.42.1:8080/video
```

**UDP Streams (Port 5600):**
```
udp://@:5600
udp://@192.168.42.1:5600
```

### Other Common Camera IPs:
- **192.168.43.1**
- **192.168.1.1**
- **192.168.0.1**
- **192.168.144.1**

Just replace `192.168.42.1` with the actual IP in the URLs above.

---

## Troubleshooting

### Camera Not Found?

1. **Connect to Camera's WiFi**
   - Look for WiFi network named "SharkX", "Drone", "CAM", or similar
   - Default password often: `12345678` or `88888888`

2. **Check Camera is in Transmission Mode**
   - Camera must be powered on
   - VTX (Video Transmitter) must be active
   - Check for LED indicators

3. **Verify IP Address**
   - After connecting to camera WiFi, run: `ipconfig` (Windows) or `ifconfig` (Linux)
   - Your computer should get an IP like `192.168.42.X`
   - Camera is usually at `192.168.42.1`

### Stream Won't Play?

1. **Try Different URLs**
   - Camera might use a specific stream path
   - Try all RTSP URLs listed above

2. **Check Authentication**
   - Some cameras need credentials
   - Try: `rtsp://admin:admin@192.168.42.1:554/stream`
   - Common credentials:
     - `admin:admin`
     - `admin:12345`
     - `root:root`

3. **Try UDP Instead**
   - In VLC: Media → Open Network Stream
   - Enter: `udp://@:5600`
   - Camera must be actively streaming

4. **Reduce Video Cache**
   - VLC: Tools → Preferences → Input/Codecs
   - Network Caching: Set to `300ms` or lower
   - Helps with live streams

### 5.8GHz Wireless Note

If your camera uses **5.8GHz analog video transmission**:
- This requires a dedicated 5.8GHz receiver (like FPV goggles or receiver module)
- It's NOT WiFi - different technology
- You'll need hardware like:
  - FPV goggles
  - 5.8GHz receiver module + display
  - Ground station with 5.8GHz receiver

---

## Alternative: Direct WiFi Connection

If camera creates its own WiFi network:

1. **Find Camera WiFi**
   - Look in Windows WiFi list
   - Network name might be: `SharkX-XXXX`, `Drone-XXXX`, `CAM-XXXX`

2. **Connect to it**
   - Default password: `12345678`, `88888888`, or `password`

3. **Run Scanner**
   ```bash
   python find_camera_ip.py
   ```

4. **Try IP 192.168.42.1 or 192.168.43.1**

---

## Quick Command Reference

### Windows: Find your IP after connecting to camera WiFi
```powershell
ipconfig | Select-String "IPv4"
```

### Test if camera responds
```powershell
ping 192.168.42.1
```

### Open stream in VLC (replace IP)
```powershell
& "C:\Program Files\VideoLAN\VLC\vlc.exe" rtsp://192.168.42.1:554/stream
```

---

## Working Configuration Examples

Based on the firmware analysis, try these first:

### Configuration 1: RTSP (Most likely)
```
rtsp://192.168.42.1:554/stream
```

### Configuration 2: UDP (If firmware streams UDP)
```
udp://@:5600
```
Then make sure camera is transmitting and your computer is on same network.

### Configuration 3: HTTP MJPEG
```
http://192.168.42.1/video
```

---

## Next Steps If Nothing Works

1. **Check Image Transmission Module**
   - Located in: `Firmware Upgrade/Image Transmission/`
   - Firmware: `SD4_IT_20220705_01.01.00.bin` (5.8G) or `24g20220909.bin` (2.4G)
   - Module might need separate configuration

2. **Try Putty/SSH**
   - Tools available in: `Image Transmission/upgrade_tools/`
   - `putty.exe`, `plink.exe` available
   - Common drone camera SSH: `root@192.168.42.1` (password: `12345` or `root`)

3. **Check for OpenIPC**
   - Some drones use OpenIPC firmware
   - If so, stream at: `rtsp://192.168.x.x:554/stream=0`
   - Web interface: `http://192.168.x.x/`

Good luck! Run `python find_camera_ip.py` to start scanning.
