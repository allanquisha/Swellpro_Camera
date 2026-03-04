# Quick Network Device Scanner
# Finds all devices on 192.168.2.x network and tests for camera RTSP streams

Write-Host "================================" -ForegroundColor Cyan
Write-Host "Network Device Scanner" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

# Get your IP to confirm subnet
$myIP = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like '192.168.2.*' } | Select-Object -First 1

if ($myIP) {
    Write-Host "Your IP: $($myIP.IPAddress)" -ForegroundColor Green
} else {
    Write-Host "WARNING: You're not on 192.168.2.x network!" -ForegroundColor Red
    $myIP = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | Select-Object -First 1
    Write-Host "Your IP: $($myIP.IPAddress)" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Scanning 192.168.2.0/24 network..." -ForegroundColor Yellow
Write-Host "This will take 30-60 seconds..." -ForegroundColor DarkGray
Write-Host ""

$foundDevices = @()
$subnet = "192.168.2"

# Quick scan - common IPs first
$priorityIPs = @(1, 2, 100, 101, 218, 254)
Write-Host "[Quick Scan] Testing common IPs..." -ForegroundColor Cyan

foreach ($last in $priorityIPs) {
    $ip = "$subnet.$last"
    $ping = Test-Connection -ComputerName $ip -Count 1 -Quiet -ErrorAction SilentlyContinue
    if ($ping) {
        Write-Host "  $ip - ALIVE" -ForegroundColor Green
        $foundDevices += $ip
    }
}

# Full scan if needed
Write-Host ""
$continue = Read-Host "Found $($foundDevices.Count) devices. Do full scan (1-254)? (y/n)"

if ($continue -eq 'y') {
    Write-Host ""
    Write-Host "[Full Scan] Testing all 254 addresses..." -ForegroundColor Cyan
    Write-Host "Progress: " -NoNewline
    
    for ($i = 1; $i -le 254; $i++) {
        if ($i % 25 -eq 0) {
            Write-Host "$i " -NoNewline -ForegroundColor DarkGray
        }
        
        $ip = "$subnet.$i"
        if ($foundDevices -notcontains $ip) {
            $ping = Test-Connection -ComputerName $ip -Count 1 -Quiet -ErrorAction SilentlyContinue -TimeoutSeconds 1
            if ($ping) {
                Write-Host ""
                Write-Host "  $ip - ALIVE" -ForegroundColor Green
                $foundDevices += $ip
            }
        }
    }
    Write-Host ""
}

# Test for RTSP on found devices
Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "Testing for camera RTSP streams..." -ForegroundColor Yellow
Write-Host ""

$cameraIPs = @()

foreach ($ip in $foundDevices) {
    Write-Host "Testing $ip..." -NoNewline
    
    # Test RTSP port 554
    try {
        $tcpClient = New-Object System.Net.Sockets.TcpClient
        $connect = $tcpClient.BeginConnect($ip, 554, $null, $null)
        $wait = $connect.AsyncWaitHandle.WaitOne(1000, $false)
        
        if ($wait) {
            $tcpClient.EndConnect($connect)
            Write-Host " - RTSP PORT 554 OPEN!" -ForegroundColor Green
            $cameraIPs += $ip
        } else {
            Write-Host " - No RTSP" -ForegroundColor DarkGray
        }
        $tcpClient.Close()
    } catch {
        Write-Host " - No RTSP" -ForegroundColor DarkGray
    }
}

# Display results
Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host "RESULTS" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "All devices found:" -ForegroundColor Yellow
foreach ($ip in $foundDevices) {
    if ($ip -eq "192.168.2.1") {
        Write-Host "  $ip (Remote Controller)" -ForegroundColor White
    } elseif ($cameraIPs -contains $ip) {
        Write-Host "  $ip (CAMERA - RTSP AVAILABLE)" -ForegroundColor Green
    } else {
        Write-Host "  $ip" -ForegroundColor Gray
    }
}

Write-Host ""

if ($cameraIPs.Count -gt 0) {
    Write-Host "CAMERA STREAMS FOUND!" -ForegroundColor Green
    Write-Host "Try these in VLC (Ctrl+N):" -ForegroundColor Cyan
    Write-Host ""
    
    foreach ($ip in $cameraIPs) {
        Write-Host "  rtsp://$ip:554/stream" -ForegroundColor Yellow
        Write-Host "  rtsp://$ip:554/h264" -ForegroundColor Yellow
        Write-Host "  http://$ip:8080" -ForegroundColor Yellow
        Write-Host ""
    }
    
    # Try to open VLC automatically
    $openVLC = Read-Host "Try to open first stream in VLC? (y/n)"
    if ($openVLC -eq 'y') {
        $streamURL = "rtsp://$($cameraIPs[0]):554/stream"
        Write-Host ""
        Write-Host "Opening: $streamURL" -ForegroundColor Cyan
        Start-Process "vlc" -ArgumentList $streamURL -ErrorAction SilentlyContinue
    }
} else {
    Write-Host "No camera streams found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting:" -ForegroundColor Yellow
    Write-Host "  - Is camera powered ON?" -ForegroundColor White
    Write-Host "  - Did camera connect to WiFi? (check LED indicators)" -ForegroundColor White
    Write-Host "  - Wait 60+ seconds after power-on" -ForegroundColor White
    Write-Host "  - Check USB debug log: Get-Content D:\DBGLOG.TXT" -ForegroundColor White
}

Write-Host ""
Write-Host "================================" -ForegroundColor Cyan
Write-Host ""
