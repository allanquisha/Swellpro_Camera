# SharkX Drone Camera - Reverse Engineering Analysis Guide

## Overview
This guide covers how to analyze the SharkX firmware tools to discover camera connection protocols, network configurations, and streaming methods.

---

## Key Files to Analyze

### 1. USB Camera Communication Library ⭐ **HIGHEST PRIORITY**
**File:** `USB_CAM.dll`
- **Location:** Multiple camera firmware folders
  - `GC3-S\GC3-SCamera\GC3-S_V1.2.9-3\GC3-S_V1.2.9-3\download\USB_CAM.dll`
  - `GC2-S\GC2-S Camera Firmware\GC2-S_V1.0.3(r_svn3562)2\GC2-S_V1.0.3(r_svn3562)2\download\USB_CAM.dll`
  - `FAC\FAC Camera\FAC_V1.1.6_20220411\download\USB_CAM.dll`
- **MD5:** ADA07DC375DEF60DFA5154734CD68279
- **Tool:** IDA Pro / Ghidra
- **What to look for:**
  - USB vendor commands and control transfers
  - Camera initialization sequences
  - Image/video stream retrieval functions
  - Network streaming initialization (UDP/TCP)
  - RTSP server setup code
  - IP configuration functions
  - Port numbers hardcoded in the binary

### 2. Firmware Update Tools (.NET) ⭐ **PRIORITY**
**Files:** `SharkFirmwareV2.exe` (Multiple locations)
- **Locations:**
  - `GC3-S\GC3-SGimbal\FW_SD5.GC3_02.39.2140\FirmwareToolV2\SharkFirmwareV2.exe`
  - `GC3-T\GC3-TGimbal\FW_SD4.GC3T_02.39.1633\FirmwareToolV2\SharkFirmwareV2.exe`
  - `GC2-S\GC2-S Gimbal Firmware\FW_SD5.GC2_02.39.1116\FirmwareToolV2\SharkFirmwareV2.exe`
  - `GC1-S\GC1-S Gimbal\02.39.2140\FirmwareToolV2\SharkFirmwareV2.exe`
- **Tool:** dnSpy (It's a .NET application)
- **What to look for:**
  - Serial port communication code
  - Device discovery/enumeration routines
  - Network socket connections
  - Camera configuration commands
  - Video stream URLs being constructed
  - Default IP addresses and ports
  - Communication protocol classes

### 3. Flight Tools (.NET) ⭐ **PRIORITY**
**File:** `SharkTools_V2.exe`
- **Locations:**
  - `SD4FlightControl\Firmware_Tools\SharkTools_V2.exe`
  - `SD4RemoteControl\Frimware_Tools\SharkTools_V2.exe`
  - `Flight Logs Tool (SharkTools)\SharkTools7.0B\SharkTools7.0B\SharkTools_V2.exe`
- **Tool:** dnSpy
- **What to look for:**
  - Telemetry stream connections
  - Serial/COM port configurations
  - Network discovery code
  - MAVLink or custom protocol parsers
  - Connection establishment routines

### 4. Image Transmission Upgrade Tool (Qt/C++)
**File:** `opUpgrade.exe`
- **Location:** `Image Transmission\upgrade_tools\opUpgrade.exe`
- **Tool:** IDA Pro / Ghidra
- **What to look for:**
  - SSH/Telnet connection code (note: putty.exe, plink.exe, pscp.exe are present)
  - Default credentials for image TX modules
  - IP addresses for 2.4G and 5.8G modules
  - Firmware upload protocols
  - Configuration file parsing

### 5. Camera Configuration Tools
**Files:** 
- `SetReg.exe` - Register configuration
- `SetPara.exe` - Parameter configuration
- **Location:** `GC3-S\GC3-SCamera\GC3-S_V1.2.9-3\GC3-S_V1.2.9-3\download\`
- **Tool:** IDA Pro / Ghidra (.NET tools might use dnSpy)
- **What to look for:**
  - Camera register addresses
  - I2C/SPI communication protocols
  - USB control transfer functions
  - Parameter format and structure

---

## Analysis Workflow

### Step 1: Start with .NET Applications (dnSpy)
These are easiest to reverse engineer due to managed code.

#### dnSpy Analysis Commands:
```batch
# Open SharkFirmwareV2.exe in dnSpy
# Look for these namespaces/classes:
- Connection / Network / Serial classes
- Camera / Device / Discovery classes
- Stream / Video / RTSP classes
- Configuration / Settings classes
```

#### Key strings to search for in dnSpy:
- `rtsp://`
- `http://`
- `192.168`
- `COM` or `Serial`
- `5600`, `5000`, `8000`, `554` (common ports)
- `connect`, `stream`, `camera`
- `UDP`, `TCP`, `RTSP`

### Step 2: Analyze USB_CAM.dll (IDA Pro/Ghidra)
This native DLL handles the actual camera communication.

#### IDA Pro / Ghidra Analysis Steps:
1. Load `USB_CAM.dll`
2. Look for exported functions (Exports window)
3. Search for strings containing:
   ```
   - "192.168"
   - "rtsp://"
   - "udp://"
   - ":554"
   - ":5600"
   - "stream"
   - "video"
   - "connect"
   - "init"
   ```
4. Find USB vendor commands (look for 0x04fc and 0x5380)
5. Trace function calls from exports to network socket creation
6. Look for `socket()`, `bind()`, `connect()`, `sendto()`, `recvfrom()`

#### Key Function Patterns to Find:
```c
// Camera initialization
int InitCamera(int vendor_id, int product_id);

// Stream setup
int StartVideoStream(char* ip_address, int port);

// UDP stream receiver
int ReceiveUDPStream(int port);

// RTSP URL builder
char* GetStreamURL(char* camera_ip);
```

### Step 3: Check Configuration Files
Already present in the workspace - these contain valuable information!

#### Key config files analyzed:
- `USB_CAM5000.ini` - USB camera configuration
  - VendorID: 0x04fc
  - ProductID: 0x5380
  - Contains register addresses and modes
  
#### Extract more info:
```powershell
# Search all INI files for network-related settings
Get-ChildItem -Recurse -Filter "*.ini" | Select-String -Pattern "192\.168|rtsp|udp|port|stream" -CaseSensitive:$false
```

---

## Specific Analysis Tasks

### Task 1: Find Default Camera IP Address
**Files to check:**
1. `SharkFirmwareV2.exe` (dnSpy) - Look for hardcoded IP in connection dialog
2. `USB_CAM.dll` (IDA/Ghidra) - Search for "192.168" string
3. Configuration INI files

**Common drone camera IPs:**
- 192.168.42.1
- 192.168.43.1
- 192.168.1.1
- 192.168.0.1

### Task 2: Find Streaming Protocol
**Files to check:**
1. `USB_CAM.dll` - Look for RTSP/UDP initialization
2. Camera version notes (`版本说明.txt`) - mentions UDP image transmission

**Expected findings:**
- UDP streaming on port 5600 or 5000
- Possible H.264 encoding
- Raw UDP packets with custom frame headers

### Task 3: Discover Serial Commands
**Files to check:**
1. `SharkFirmwareV2.exe` (dnSpy) - Serial port communication class
2. `SharkTools_V2.exe` (dnSpy) - Flight control communication

**Look for:**
- Baud rates (likely 115200 or 921600)
- Command protocols (MAVLink, custom binary, or text-based)
- Response parsing

### Task 4: Find WiFi Configuration
**Files to check:**
1. Firmware binary images in `Image Transmission Firmware/`
2. `opUpgrade.exe` - May contain WiFi setup commands

**Tools:**
```bash
# Extract strings from firmware
strings 24g20220909.bin | grep -i "ssid\|password\|wifi\|192.168"
strings SD4_IT_20220705_01.01.00.bin | grep -i "ssid\|password\|wifi\|192.168"
```

---

## Expected Discoveries

Based on the firmware structure, you should find:

### Connection Method 1: USB Direct
- USB Vendor/Product ID: 0x04fc/0x5380
- Video streamed via USB bulk transfers
- Control via USB vendor commands

### Connection Method 2: WiFi Network Stream
- Camera creates WiFi AP or connects to existing network
- Default IP: Likely 192.168.42.1 or 192.168.43.1
- Streaming: UDP on port 5600 (H.264) or RTSP on port 554
- Control: HTTP API on port 80/8080 or custom UDP protocol

### Connection Method 3: Serial/MAVLink (Control only)
- COM port at 115200 or 921600 baud
- For flight control and telemetry
- Camera control via MAVLink or custom protocol

### Connection Method 4: 2.4G/5.8G Wireless (Not accessible via WiFi)
- Proprietary radio link
- Requires dedicated receiver hardware
- Used for long-range FPV video transmission

---

## Quick Start Commands

### Using dnSpy:
```batch
# 1. Download dnSpy from: https://github.com/dnSpy/dnSpy/releases
# 2. Open SharkFirmwareV2.exe
# 3. Press Ctrl+Shift+K to search all assemblies
# 4. Search for: "rtsp" "192.168" "5600" "COM" "Serial"
# 5. Right-click interesting methods -> Analyze
```

### Using IDA Pro:
```batch
# 1. Open USB_CAM.dll in IDA Pro
# 2. Wait for auto-analysis to complete
# 3. View -> Open subviews -> Exports
# 4. Edit -> Search -> Text -> "192.168"
# 5. Edit -> Search -> Sequence of bytes -> Look for IP in hex
# Example: 192.168.42.1 = C0 A8 2A 01
```

### Using Ghidra:
```batch
# 1. Create new project in Ghidra
# 2. Import USB_CAM.dll
# 3. Analyze with default options
# 4. Search -> For Strings -> Filter: "192" or "rtsp"
# 5. Search -> Memory -> Search for hex: C0 A8 (192.168.x.x prefix)
# 6. Window -> Defined Strings to see all strings
```

---

## Network Scanning Script

While analyzing, use this PowerShell script to scan for active cameras:

```powershell
# Quick network camera finder
$commonIPs = @(
    "192.168.1.1", "192.168.0.1", "192.168.2.1",
    "192.168.42.1", "192.168.43.1", "10.0.0.1"
)
$ports = @(80, 554, 5600, 5000, 8080, 8000)

foreach ($ip in $commonIPs) {
    foreach ($port in $ports) {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $connect = $tcp.BeginConnect($ip, $port, $null, $null)
        $wait = $connect.AsyncWaitHandle.WaitOne(300, $false)
        if ($wait -and $tcp.Connected) {
            Write-Host "[+] $ip`:$port is OPEN" -ForegroundColor Green
        }
        $tcp.Close()
    }
}
```

---

## Post-Analysis: Testing Connections

Once you discover the connection details:

### Test USB Connection:
```python
import usb.core
dev = usb.core.find(idVendor=0x04fc, idProduct=0x5380)
if dev:
    print("Camera found!")
    # Based on RE findings, send init commands
```

### Test RTSP Stream:
```python
import cv2
# Replace with discovered IP/port
url = "rtsp://192.168.42.1:554/stream"
cap = cv2.VideoCapture(url)
ret, frame = cap.read()
```

### Test UDP Stream:
```python
import socket
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind(('0.0.0.0', 5600))  # Replace with discovered port
while True:
    data, addr = sock.recvfrom(65536)
    print(f"Received {len(data)} bytes from {addr}")
```

---

## Summary Priority List

1. ⭐ **FIRST:** Analyze `SharkFirmwareV2.exe` with dnSpy (easiest, fastest results)
2. ⭐ **SECOND:** Analyze `USB_CAM.dll` with IDA Pro/Ghidra (core communication)
3. **THIRD:** Analyze `SharkTools_V2.exe` with dnSpy (additional protocols)
4. **FOURTH:** Extract strings from firmware binaries
5. **FIFTH:** Analyze `opUpgrade.exe` for SSH/network access

**Expected time:**
- dnSpy analysis: 30-60 minutes
- IDA/Ghidra analysis: 2-4 hours
- Testing discovered protocols: 1-2 hours

---

## Additional Resources in Workspace

- `USB_CAM5000.ini` - Camera register map and USB configuration
- `版本说明.txt` - Version notes mentioning UDP fixes and WiFi issues
- `upgradeWithConfig.txt` / `upgradeWithoutConfig.txt` - Upgrade commands
- `putty.exe`, `plink.exe`, `pscp.exe` - SSH tools (suggests remote access capability)

Good luck with your reverse engineering! 🔍
