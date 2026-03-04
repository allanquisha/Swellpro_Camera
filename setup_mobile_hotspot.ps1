# Setup Mobile Hotspot for SharkX Camera
# Right-click and select "Run with PowerShell" as Administrator

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "SharkX Camera Mobile Hotspot Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Camera WiFi Settings:" -ForegroundColor Yellow
Write-Host "  SSID: SBC_DB7887"
Write-Host "  Password: 12345678"
Write-Host "  Network: 192.168.2.x"
Write-Host ""

# Check if running as administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "ERROR: This script must be run as Administrator!" -ForegroundColor Red
    Write-Host "Right-click the script and select 'Run as Administrator'" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "[1/5] Checking Mobile Hotspot capability..." -ForegroundColor Cyan

# Enable Mobile Hotspot settings
try {
    # Set the SSID and Password using registry (works on Windows 10/11)
    $regPath = "HKLM:\SYSTEM\CurrentControlSet\Services\WlanSvc\Parameters\HostedNetworkSettings"
    
    # Configure using netsh commands for Mobile Hotspot
    Write-Host "[2/5] Configuring Mobile Hotspot SSID and password..." -ForegroundColor Cyan
    
    # Use WinRT API through PowerShell
    [Windows.System.UserProfile.GlobalizationPreferences, Windows.System.UserProfile, ContentType = WindowsRuntime] | Out-Null
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    
    $asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    
    Function Await($WinRtTask, $ResultType) {
        $asTask = $asTaskGeneric.MakeGenericMethod($ResultType)
        $netTask = $asTask.Invoke($null, @($WinRtTask))
        $netTask.Wait(-1) | Out-Null
        $netTask.Result
    }
    
    [Windows.Networking.NetworkOperators.NetworkOperatorTetheringAccessPointConfiguration, Windows.Networking.NetworkOperators, ContentType = WindowsRuntime] | Out-Null
    [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager, Windows.Networking.NetworkOperators, ContentType = WindowsRuntime] | Out-Null
    
    $connectionProfile = [Windows.Networking.Connectivity.NetworkInformation, Windows.Networking.Connectivity, ContentType = WindowsRuntime]::GetInternetConnectionProfile()
    $tetheringManager = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager]::CreateFromConnectionProfile($connectionProfile)
    
    Write-Host "[3/5] Configuring hotspot settings..." -ForegroundColor Cyan
    $config = $tetheringManager.GetCurrentAccessPointConfiguration()
    $config.Ssid = "SBC_DB7887"
    $config.Passphrase = "12345678"
    
    Await ($tetheringManager.ConfigureAccessPointAsync($config)) ([Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult])
    
    Write-Host "[4/5] Starting Mobile Hotspot..." -ForegroundColor Cyan
    $result = Await ($tetheringManager.StartTetheringAsync()) ([Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult])
    
    if ($result.Status -eq 0) {
        Write-Host "[5/5] Success!" -ForegroundColor Green
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host "Mobile Hotspot Started Successfully!" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "Network Details:" -ForegroundColor Yellow
        Write-Host "  SSID: SBC_DB7887"
        Write-Host "  Password: 12345678"
        Write-Host "  Your IP: 192.168.137.1 (Windows default)"
        Write-Host ""
        Write-Host "IMPORTANT:" -ForegroundColor Yellow
        Write-Host "  Windows Mobile Hotspot uses 192.168.137.x by default"
        Write-Host "  Camera expects 192.168.2.x network"
        Write-Host ""
        Write-Host "Next Steps:" -ForegroundColor Cyan
        Write-Host "  1. Power on the drone camera"
        Write-Host "  2. Wait 30-60 seconds for camera to connect"
        Write-Host "  3. Check connected devices to find camera IP"
        Write-Host "  4. Try: rtsp://192.168.137.X:554/stream in VLC"
        Write-Host "     (X will be the camera's assigned IP, likely 192.168.137.2 or higher)"
        Write-Host ""
    } else {
        Write-Host "ERROR: Failed to start Mobile Hotspot. Status: $($result.Status)" -ForegroundColor Red
        Write-Host "Error details: $($result.AdditionalErrorMessage)" -ForegroundColor Red
    }
    
} catch {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host "Automated setup failed - Using GUI method" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Please configure Mobile Hotspot manually:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "1. Press Win+I to open Settings" -ForegroundColor White
    Write-Host "2. Go to: Network & Internet -> Mobile hotspot" -ForegroundColor White
    Write-Host "3. Click 'Edit' under Network name and password" -ForegroundColor White
    Write-Host "4. Set:" -ForegroundColor White
    Write-Host "   - Network name: SBC_DB7887" -ForegroundColor Yellow
    Write-Host "   - Network password: 12345678" -ForegroundColor Yellow
    Write-Host "5. Click 'Save'" -ForegroundColor White
    Write-Host "6. Toggle Mobile hotspot to 'On'" -ForegroundColor White
    Write-Host ""
    Write-Host "Error details: $_" -ForegroundColor DarkGray
    Write-Host ""
    
    # Try to open Settings app
    Write-Host "Opening Windows Settings..." -ForegroundColor Cyan
    Start-Process "ms-settings:network-mobilehotspot"
}

Write-Host ""
pause
