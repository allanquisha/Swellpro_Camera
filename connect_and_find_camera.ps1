# Complete Automated Camera Discovery Script
# Works offline - no internet needed
# Connects to drone WiFi, finds camera, tests RTSP streams

param(
    [string]$SSID = "SBC_DB7887",
    [string]$Password = "12345678"
)

$ErrorActionPreference = "Continue"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Drone Camera Discovery & Streaming Tool" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Connect to drone WiFi
Write-Host "[1/5] Connecting to drone WiFi: $SSID" -ForegroundColor Yellow
Write-Host "      (This will disconnect your internet)" -ForegroundColor DarkYellow
Write-Host ""

# Check if network exists
$networks = netsh wlan show networks
if ($networks -match $SSID) {
    Write-Host "      Found network '$SSID'" -ForegroundColor Green
} else {
    Write-Host "      WARNING: Network '$SSID' not visible" -ForegroundColor Red
    Write-Host "      Make sure the drone remote is powered ON" -ForegroundColor Yellow
    Write-Host ""
    $continue = Read-Host "Continue anyway? (y/n)"
    if ($continue -ne 'y') {
        exit 1
    }
}

# Create WiFi profile if it doesn't exist
$profileXml = @"
<?xml version="1.0"?>
<WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1">
    <name>$SSID</name>
    <SSIDConfig>
        <SSID>
            <name>$SSID</name>
        </SSID>
    </SSIDConfig>
    <connectionType>ESS</connectionType>
    <connectionMode>auto</connectionMode>
    <MSM>
        <security>
            <authEncryption>
                <authentication>WPA2PSK</authentication>
                <encryption>AES</encryption>
                <useOneX>false</useOneX>
            </authEncryption>
            <sharedKey>
                <keyType>passPhrase</keyType>
                <protected>false</protected>
                <keyMaterial>$Password</keyMaterial>
            </sharedKey>
        </security>
    </MSM>
</WLANProfile>
"@

$profilePath = "$env:TEMP\drone_wifi_profile.xml"
$profileXml | Out-File -FilePath $profilePath -Encoding UTF8

# Add profile and connect
Write-Host "      Creating WiFi profile..." -ForegroundColor Cyan
netsh wlan add profile filename="$profilePath" | Out-Null

Write-Host "      Connecting..." -ForegroundColor Cyan
netsh wlan connect name="$SSID" | Out-Null

Write-Host "      Waiting for connection (15 seconds)..." -ForegroundColor Cyan
Start-Sleep -Seconds 15

# Verify connection
$connectedSSID = (netsh wlan show interfaces | Select-String "SSID" | Select-Object -First 1).ToString()
if ($connectedSSID -match $SSID) {
    Write-Host "      Connected successfully!" -ForegroundColor Green
} else {
    Write-Host "      Connection may have failed!" -ForegroundColor Red
    Write-Host "      Current connection: $connectedSSID" -ForegroundColor Yellow
}

Start-Sleep -Seconds 3

# Step 2: Get IP address
Write-Host ""
Write-Host "[2/5] Getting your IP address..." -ForegroundColor Yellow
$myIP = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { 
    $_.IPAddress -notlike '127.*' -and 
    $_.IPAddress -notlike '169.254.*' 
} | Select-Object -First 1

if ($myIP) {
    Write-Host "      Your IP: $($myIP.IPAddress)" -ForegroundColor Green
    $subnet = $myIP.IPAddress -replace '\.\d+$', ''
    Write-Host "      Subnet: $subnet.0/24" -ForegroundColor Green
} else {
    Write-Host "      Could not get IP address!" -ForegroundColor Red
    $subnet = "192.168.1"
    Write-Host "      Using default subnet: $subnet.0/24" -ForegroundColor Yellow
}

# Step 3: Scan for camera
Write-Host ""
Write-Host "[3/5] Scanning for camera on network..." -ForegroundColor Yellow
Write-Host "      This may take 30-60 seconds..." -ForegroundColor DarkYellow
Write-Host ""

$foundDevices = @()
$commonIPs = @(
    "$subnet.1",    # Usually the gateway (remote controller)
    "$subnet.2",    # First DHCP client
    "$subnet.100",  # Common camera IP
    "$subnet.101",
    "$subnet.218"   # From debug log
)

# Quick ping scan
foreach ($ip in $commonIPs) {
    Write-Host "      Testing: $ip" -NoNewline
    $ping = Test-Connection -ComputerName $ip -Count 1 -Quiet -ErrorAction SilentlyContinue
    if ($ping) {
        Write-Host " - ALIVE" -ForegroundColor Green
        $foundDevices += $ip
    } else {
        Write-Host " - No response" -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "      Found $($foundDevices.Count) responding devices" -ForegroundColor Cyan

# Step 4: Test RTSP streams
Write-Host ""
Write-Host "[4/5] Testing RTSP streams on found devices..." -ForegroundColor Yellow
Write-Host ""

$workingStreams = @()

foreach ($ip in $foundDevices) {
    Write-Host "      Testing RTSP on $ip..." -ForegroundColor Cyan
    
    # Test common RTSP ports
    $ports = @(554, 8554)
    foreach ($port in $ports) {
        try {
            $tcpClient = New-Object System.Net.Sockets.TcpClient
            $connect = $tcpClient.BeginConnect($ip, $port, $null, $null)
            $wait = $connect.AsyncWaitHandle.WaitOne(1000, $false)
            
            if ($wait) {
                $tcpClient.EndConnect($connect)
                Write-Host "        Port $port - OPEN" -ForegroundColor Green
                
                # Add stream URLs
                $workingStreams += @{
                    IP = $ip
                    Port = $port
                    URL = "rtsp://$ip:$port/stream"
                }
                $workingStreams += @{
                    IP = $ip
                    Port = $port
                    URL = "rtsp://$ip:$port/h264"
                }
            } else {
                Write-Host "        Port $port - Closed" -ForegroundColor DarkGray
            }
            $tcpClient.Close()
        } catch {
            Write-Host "        Port $port - No response" -ForegroundColor DarkGray
        }
    }
}

# Step 5: Display results
Write-Host ""
Write-Host "[5/5] Results Summary" -ForegroundColor Yellow
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

if ($workingStreams.Count -eq 0) {
    Write-Host "No RTSP streams found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting:" -ForegroundColor Yellow
    Write-Host "  1. Make sure camera is powered ON" -ForegroundColor White
    Write-Host "  2. Verify drone remote is ON and camera is connected" -ForegroundColor White
    Write-Host "  3. Wait 30+ seconds after powering on" -ForegroundColor White
    Write-Host "  4. Check camera debug log on USB drive D:\" -ForegroundColor White
    Write-Host ""
    Write-Host "Devices found on network:" -ForegroundColor Yellow
    foreach ($ip in $foundDevices) {
        Write-Host "  - $ip" -ForegroundColor White
    }
} else {
    Write-Host "Found potential camera streams!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Try these URLs in VLC:" -ForegroundColor Cyan
    Write-Host "(Media -> Open Network Stream -> paste URL)" -ForegroundColor DarkGray
    Write-Host ""
    
    $workingStreams | Select-Object -Unique -Property URL | ForEach-Object {
        Write-Host "  $($_.URL)" -ForegroundColor Yellow
    }
    
    Write-Host ""
    Write-Host "Also try HTTP streams:" -ForegroundColor Cyan
    foreach ($device in ($workingStreams | Select-Object -Unique -Property IP)) {
        Write-Host "  http://$($device.IP):8080" -ForegroundColor Yellow
        Write-Host "  http://$($device.IP):80" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "VLC Quick Start:" -ForegroundColor Green
Write-Host "  1. Open VLC Media Player" -ForegroundColor White
Write-Host "  2. Press Ctrl+N" -ForegroundColor White
Write-Host "  3. Paste one of the URLs above" -ForegroundColor White
Write-Host "  4. Click Play" -ForegroundColor White
Write-Host ""
Write-Host "To reconnect to your normal WiFi:" -ForegroundColor Green
Write-Host "  netsh wlan disconnect" -ForegroundColor White
Write-Host "  netsh wlan connect name=`"YourNormalWiFi`"" -ForegroundColor White
Write-Host ""

# Save results to file
$resultsFile = "camera_discovery_results.txt"
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

$output = @"
Camera Discovery Results
========================
Time: $timestamp
Network: $SSID
Your IP: $($myIP.IPAddress)

Found Devices:
$($foundDevices | ForEach-Object { "  - $_" } | Out-String)

RTSP Stream URLs:
$($workingStreams | Select-Object -Unique -Property URL | ForEach-Object { "  $($_.URL)" } | Out-String)

HTTP URLs:
$($workingStreams | Select-Object -Unique -Property IP | ForEach-Object { 
    "  http://$($_.IP):8080"
    "  http://$($_.IP):80"
} | Out-String)
"@

$output | Out-File -FilePath $resultsFile -Encoding UTF8
Write-Host "Results saved to: $resultsFile" -ForegroundColor Green
Write-Host ""

pause
