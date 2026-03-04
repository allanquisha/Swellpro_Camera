# Reverse Engineering Tools Installation Guide
# For analyzing SharkX Drone Camera Firmware

Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 79) -ForegroundColor Cyan
Write-Host "Reverse Engineering Tools - Installation Check & Setup" -ForegroundColor Cyan
Write-Host ("=" * 80) -ForegroundColor Cyan
Write-Host ""

# Check if tools are installed
$toolsFound = @()
$toolsMissing = @()

Write-Host "[*] Checking for installed reverse engineering tools..." -ForegroundColor Yellow
Write-Host ""

# Check for dnSpy
$dnspyLocations = @(
    "C:\dnSpy\dnSpy.exe",
    "C:\Tools\dnSpy\dnSpy.exe",
    "$env:USERPROFILE\Desktop\dnSpy\dnSpy.exe",
    "$env:USERPROFILE\Downloads\dnSpy\dnSpy.exe"
)

$dnspyFound = $false
foreach ($location in $dnspyLocations) {
    if (Test-Path $location) {
        $toolsFound += @{ Name = "dnSpy"; Path = $location }
        Write-Host "[✓] dnSpy found: $location" -ForegroundColor Green
        $dnspyFound = $true
        break
    }
}
if (-not $dnspyFound) {
    $toolsMissing += "dnSpy"
    Write-Host "[✗] dnSpy not found" -ForegroundColor Red
}

# Check for Ghidra
$ghidraLocations = @(
    "C:\ghidra*\ghidraRun.bat",
    "C:\Tools\ghidra*\ghidraRun.bat",
    "$env:USERPROFILE\ghidra*\ghidraRun.bat"
)

$ghidraFound = $false
foreach ($pattern in $ghidraLocations) {
    $found = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) {
        $toolsFound += @{ Name = "Ghidra"; Path = $found.FullName }
        Write-Host "[✓] Ghidra found: $($found.FullName)" -ForegroundColor Green
        $ghidraFound = $true
        break
    }
}
if (-not $ghidraFound) {
    $toolsMissing += "Ghidra"
    Write-Host "[✗] Ghidra not found" -ForegroundColor Red
}

# Check for IDA Pro
$idaLocations = @(
    "C:\Program Files\IDA*\ida64.exe",
    "C:\Program Files (x86)\IDA*\ida.exe",
    "C:\IDA*\ida64.exe"
)

$idaFound = $false
foreach ($pattern in $idaLocations) {
    $found = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) {
        $toolsFound += @{ Name = "IDA Pro"; Path = $found.FullName }
        Write-Host "[✓] IDA Pro found: $($found.FullName)" -ForegroundColor Green
        $idaFound = $true
        break
    }
}
if (-not $idaFound) {
    $toolsMissing += "IDA Pro"
    Write-Host "[✗] IDA Pro not found" -ForegroundColor Red
}

Write-Host ""
Write-Host "=" -NoNewline -ForegroundColor Yellow
Write-Host ("=" * 79) -ForegroundColor Yellow
Write-Host "Installation Instructions" -ForegroundColor Yellow
Write-Host ("=" * 80) -ForegroundColor Yellow
Write-Host ""

if ($toolsMissing.Count -gt 0) {
    Write-Host "The following tools need to be installed:" -ForegroundColor Yellow
    Write-Host ""
    
    foreach ($tool in $toolsMissing) {
        Write-Host "[$tool]" -ForegroundColor Cyan
        
        switch ($tool) {
            "dnSpy" {
                Write-Host "  Description: .NET assembly debugger and editor (FREE)" -ForegroundColor Gray
                Write-Host "  Download:    https://github.com/dnSpy/dnSpy/releases" -ForegroundColor White
                Write-Host "  Latest:      dnSpy-net-win64.zip (portable no install needed)" -ForegroundColor Gray
                Write-Host "  Installation:" -ForegroundColor Gray
                Write-Host "    1. Download the latest release ZIP file" -ForegroundColor DarkGray
                Write-Host "    2. Extract to C:\Tools\dnSpy or C:\dnSpy" -ForegroundColor DarkGray
                Write-Host "    3. Run dnSpy.exe" -ForegroundColor DarkGray
                Write-Host "  Priority:    ⭐⭐⭐ HIGHEST - Start here!" -ForegroundColor Green
                Write-Host ""
            }
            
            "Ghidra" {
                Write-Host "  Description: NSA's software reverse engineering suite (FREE)" -ForegroundColor Gray
                Write-Host "  Download:    https://ghidra-sre.org/" -ForegroundColor White
                Write-Host "  Latest:      ghidra_11.0_PUBLIC.zip" -ForegroundColor Gray
                Write-Host "  Requirements: Java JDK 17 or later" -ForegroundColor Yellow
                Write-Host "  Installation:" -ForegroundColor Gray
                Write-Host "    1. Install Java JDK 17: https://adoptium.net/" -ForegroundColor DarkGray
                Write-Host "    2. Download Ghidra ZIP" -ForegroundColor DarkGray
                Write-Host "    3. Extract to C:\ghidra_11.0_PUBLIC" -ForegroundColor DarkGray
                Write-Host "    4. Run ghidraRun.bat" -ForegroundColor DarkGray
                Write-Host "  Priority:    ⭐⭐ HIGH - For USB_CAM.dll analysis" -ForegroundColor Yellow
                Write-Host ""
            }
            
            "IDA Pro" {
                Write-Host "  Description: Professional disassembler (COMMERCIAL)" -ForegroundColor Gray
                Write-Host "  Download:    https://hex-rays.com/ida-pro/" -ForegroundColor White
                Write-Host "  Cost:        ~" -NoNewline -ForegroundColor Red
                Write-Host "`$1879 (Professional) or `$489 (Home)" -ForegroundColor Red
                Write-Host "  Alternative: IDA Free version available but limited" -ForegroundColor Yellow
                Write-Host "  Free URL:    https://hex-rays.com/ida-free/" -ForegroundColor White
                Write-Host "  Installation:" -ForegroundColor Gray
                Write-Host "    1. Download IDA Free installer" -ForegroundColor DarkGray
                Write-Host "    2. Run installer and follow setup wizard" -ForegroundColor DarkGray
                Write-Host "    3. Install to C:\Program Files\IDA Freeware" -ForegroundColor DarkGray
                Write-Host "  Priority:    ⭐ MEDIUM - Ghidra is free alternative" -ForegroundColor Magenta
                Write-Host ""
            }
        }
    }
    
    Write-Host "=" -NoNewline -ForegroundColor Cyan
    Write-Host ("=" * 79) -ForegroundColor Cyan
    Write-Host "Quick Install Commands" -ForegroundColor Cyan
    Write-Host ("=" * 80) -ForegroundColor Cyan
    Write-Host ""
    
    Write-Host "# Download dnSpy (Recommended - Start Here!)" -ForegroundColor Green
    Write-Host '$dnspyUrl = "https://github.com/dnSpy/dnSpy/releases/download/v6.1.8/dnSpy-net-win64.zip"' -ForegroundColor White
    Write-Host '$dnspyZip = "$env:USERPROFILE\Downloads\dnSpy.zip"' -ForegroundColor White
    Write-Host 'Invoke-WebRequest -Uri $dnspyUrl -OutFile $dnspyZip' -ForegroundColor White
    Write-Host 'Expand-Archive -Path $dnspyZip -DestinationPath "C:\dnSpy" -Force' -ForegroundColor White
    Write-Host 'Write-Host "dnSpy installed to C:\dnSpy\dnSpy.exe" -ForegroundColor Green' -ForegroundColor White
    Write-Host ""
    
    Write-Host "# Download Ghidra (Requires Java)" -ForegroundColor Yellow
    Write-Host '# First install Java: winget install EclipseAdoptium.Temurin.17.JDK' -ForegroundColor White
    Write-Host '$ghidraUrl = "https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_11.0_build/ghidra_11.0_PUBLIC_20231222.zip"' -ForegroundColor White
    Write-Host '$ghidraZip = "$env:USERPROFILE\Downloads\ghidra.zip"' -ForegroundColor White
    Write-Host 'Invoke-WebRequest -Uri $ghidraUrl -OutFile $ghidraZip' -ForegroundColor White
    Write-Host 'Expand-Archive -Path $ghidraZip -DestinationPath "C:\" -Force' -ForegroundColor White
    Write-Host ""
    
} else {
    Write-Host "[✓] All reverse engineering tools are installed!" -ForegroundColor Green
    Write-Host ""
    foreach ($tool in $toolsFound) {
        Write-Host "  $($tool.Name): $($tool.Path)" -ForegroundColor Cyan
    }
}

Write-Host ""
Write-Host "=" -NoNewline -ForegroundColor Green
Write-Host ("=" * 79) -ForegroundColor Green
Write-Host "Next Steps - Analysis Workflow" -ForegroundColor Green
Write-Host ("=" * 80) -ForegroundColor Green
Write-Host ""

Write-Host "STEP 1: Analyze .NET Executables with dnSpy" -ForegroundColor Cyan
Write-Host "  Target: SharkFirmwareV2.exe" -ForegroundColor White
Write-Host "  Location: Firmware Upgrade\GC3-S\GC3-SGimbal\FW_SD5.GC3_02.39.2140\FirmwareToolV2\" -ForegroundColor Gray
Write-Host "  What to find: Camera IP addresses, streaming ports, connection protocols" -ForegroundColor Yellow
Write-Host ""

Write-Host "STEP 2: Analyze USB_CAM.dll with Ghidra" -ForegroundColor Cyan
Write-Host "  Target: USB_CAM.dll" -ForegroundColor White
Write-Host "  Location: Firmware Upgrade\GC3-S\GC3-SCamera\GC3-S_V1.2.9-3\GC3-S_V1.2.9-3\download\" -ForegroundColor Gray
Write-Host "  What to find: USB communication protocol, network streaming initialization" -ForegroundColor Yellow
Write-Host ""

Write-Host "STEP 3: Analyze Image Transmission Tool" -ForegroundColor Cyan
Write-Host "  Target: opUpgrade.exe" -ForegroundColor White
Write-Host "  Location: Firmware Upgrade\Image Transmission\upgrade_tools\" -ForegroundColor Gray
Write-Host "  What to find: VTX default IP, SSH credentials, streaming configuration" -ForegroundColor Yellow
Write-Host ""

Write-Host "=" -NoNewline -ForegroundColor Magenta
Write-Host ("=" * 79) -ForegroundColor Magenta
Write-Host "Alternative: Use Online Tools" -ForegroundColor Magenta
Write-Host ("=" * 80) -ForegroundColor Magenta
Write-Host ""

Write-Host "If you can't install tools locally, try these online alternatives:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  • DotPeek (Free .NET decompiler): https://www.jetbrains.com/decompiler/" -ForegroundColor Gray
Write-Host "  • ILSpy (Online .NET decompiler): https://sharplab.io/" -ForegroundColor Gray
Write-Host "  • Binary Ninja Cloud: https://cloud.binary.ninja/" -ForegroundColor Gray
Write-Host ""

Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 79) -ForegroundColor Cyan
Write-Host ""

if ($toolsMissing.Count -eq 0) {
    Write-Host "[✓] You're ready to start reverse engineering!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Run these commands to open the tools:" -ForegroundColor Yellow
    foreach ($tool in $toolsFound) {
        Write-Host "  & `"$($tool.Path)`"" -ForegroundColor White
    }
} else {
    Write-Host "[!] Install the missing tools above to begin analysis" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Recommendation: Start with dnSpy - it's free, portable, and easiest to use!" -ForegroundColor Cyan
}

Write-Host ""
