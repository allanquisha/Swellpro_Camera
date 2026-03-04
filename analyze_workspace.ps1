# SharkX Workspace Analysis Helper Script
# This script catalogs all executables and DLLs for reverse engineering

Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 79) -ForegroundColor Cyan
Write-Host "SharkX Drone Camera - Workspace Analysis Tool" -ForegroundColor Cyan
Write-Host ("=" * 80) -ForegroundColor Cyan
Write-Host ""

$workspaceRoot = "c:\Users\drone\Downloads\V05-20251031T220707Z-1-001\V05\Firmware Upgrade"

# Create analysis directory
$analysisDir = "c:\Users\drone\Downloads\V05-20251031T220707Z-1-001\ANALYSIS"
if (-not (Test-Path $analysisDir)) {
    New-Item -ItemType Directory -Path $analysisDir | Out-Null
    Write-Host "[+] Created analysis directory: $analysisDir" -ForegroundColor Green
}

# Function to get file hash safely
function Get-FileHashSafe {
    param($Path)
    try {
        return (Get-FileHash -Path $Path -Algorithm MD5).Hash
    } catch {
        return "ERROR"
    }
}

# Function to check if file is .NET assembly
function Test-DotNetAssembly {
    param($Path)
    try {
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        if ($bytes.Length -gt 2 -and $bytes[0] -eq 0x4D -and $bytes[1] -eq 0x5A) {
            # Check for .NET signature
            $peOffset = [System.BitConverter]::ToInt32($bytes, 0x3C)
            if ($peOffset -lt $bytes.Length - 200) {
                $clrOffset = $peOffset + 0xF8
                if ($clrOffset -lt $bytes.Length - 8) {
                    $clrRva = [System.BitConverter]::ToInt32($bytes, $clrOffset)
                    return $clrRva -ne 0
                }
            }
        }
        return $false
    } catch {
        return $false
    }
}

Write-Host "[*] Scanning workspace for executables and libraries..." -ForegroundColor Yellow
Write-Host ""

# Priority 1: .NET Executables (for dnSpy)
Write-Host "=" -NoNewline -ForegroundColor Green
Write-Host ("=" * 79) -ForegroundColor Green
Write-Host "PRIORITY 1: .NET Executables (Use dnSpy)" -ForegroundColor Green
Write-Host ("=" * 80) -ForegroundColor Green
Write-Host ""

$dotnetExes = @()
$exeFiles = Get-ChildItem -Path $workspaceRoot -Recurse -Filter "*.exe" -ErrorAction SilentlyContinue

foreach ($exe in $exeFiles) {
    if (Test-DotNetAssembly -Path $exe.FullName) {
        $dotnetExes += $exe
        $hash = Get-FileHashSafe -Path $exe.FullName
        Write-Host "[.NET] $($exe.Name)" -ForegroundColor Cyan
        Write-Host "       Path: $($exe.FullName)" -ForegroundColor Gray
        Write-Host "       MD5:  $hash" -ForegroundColor Gray
        Write-Host "       Size: $([math]::Round($exe.Length / 1KB, 2)) KB" -ForegroundColor Gray
        Write-Host ""
    }
}

# Priority 2: Native DLLs (for IDA/Ghidra)
Write-Host "=" -NoNewline -ForegroundColor Yellow
Write-Host ("=" * 79) -ForegroundColor Yellow
Write-Host "PRIORITY 2: Native DLLs (Use IDA Pro / Ghidra)" -ForegroundColor Yellow
Write-Host ("=" * 80) -ForegroundColor Yellow
Write-Host ""

$priorityDlls = @("USB_CAM.dll", "SharkToolsLbrary1.dll")
$foundDlls = @()

foreach ($dllName in $priorityDlls) {
    $dlls = Get-ChildItem -Path $workspaceRoot -Recurse -Filter $dllName -ErrorAction SilentlyContinue
    foreach ($dll in $dlls) {
        $foundDlls += $dll
        $hash = Get-FileHashSafe -Path $dll.FullName
        $isDotNet = Test-DotNetAssembly -Path $dll.FullName
        $type = if ($isDotNet) { "[.NET DLL]" } else { "[Native DLL]" }
        
        Write-Host "$type $($dll.Name)" -ForegroundColor Yellow
        Write-Host "       Path: $($dll.FullName)" -ForegroundColor Gray
        Write-Host "       MD5:  $hash" -ForegroundColor Gray
        Write-Host "       Size: $([math]::Round($dll.Length / 1KB, 2)) KB" -ForegroundColor Gray
        Write-Host ""
    }
}

# Priority 3: Native Executables (for IDA/Ghidra)
Write-Host "=" -NoNewline -ForegroundColor Magenta
Write-Host ("=" * 79) -ForegroundColor Magenta
Write-Host "PRIORITY 3: Native Executables (Use IDA Pro / Ghidra)" -ForegroundColor Magenta
Write-Host ("=" * 80) -ForegroundColor Magenta
Write-Host ""

$nativeExes = @()
foreach ($exe in $exeFiles) {
    if (-not (Test-DotNetAssembly -Path $exe.FullName)) {
        $nativeExes += $exe
        $hash = Get-FileHashSafe -Path $exe.FullName
        Write-Host "[Native] $($exe.Name)" -ForegroundColor Magenta
        Write-Host "       Path: $($exe.FullName)" -ForegroundColor Gray
        Write-Host "       MD5:  $hash" -ForegroundColor Gray
        Write-Host "       Size: $([math]::Round($exe.Length / 1KB, 2)) KB" -ForegroundColor Gray
        Write-Host ""
    }
}

# Configuration Files
Write-Host "=" -NoNewline -ForegroundColor Blue
Write-Host ("=" * 79) -ForegroundColor Blue
Write-Host "Configuration Files (Already analyzed - see USB_CAM5000.ini)" -ForegroundColor Blue
Write-Host ("=" * 80) -ForegroundColor Blue
Write-Host ""

$configFiles = Get-ChildItem -Path $workspaceRoot -Recurse -Include "*.ini", "*.cfg", "*.conf" -ErrorAction SilentlyContinue | Select-Object -First 10
foreach ($cfg in $configFiles) {
    Write-Host "[Config] $($cfg.Name)" -ForegroundColor Blue
    Write-Host "       Path: $($cfg.FullName)" -ForegroundColor Gray
    Write-Host ""
}

# Search for network-related strings in config files
Write-Host "=" -NoNewline -ForegroundColor Green
Write-Host ("=" * 79) -ForegroundColor Green
Write-Host "Quick String Analysis - Network Related" -ForegroundColor Green
Write-Host ("=" * 80) -ForegroundColor Green
Write-Host ""

$iniFiles = Get-ChildItem -Path $workspaceRoot -Recurse -Filter "*.ini" -ErrorAction SilentlyContinue
$patterns = @("192\.168", "rtsp", "udp", "tcp", "port", "stream", "wifi", "ssid")

foreach ($pattern in $patterns) {
    Write-Host "[*] Searching for: $pattern" -ForegroundColor Cyan
    $matches = $iniFiles | Select-String -Pattern $pattern -CaseSensitive:$false | Select-Object -First 3
    foreach ($match in $matches) {
        Write-Host "    $($match.Filename): Line $($match.LineNumber): $($match.Line.Trim())" -ForegroundColor Gray
    }
    Write-Host ""
}

# Generate analysis summary
Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 79) -ForegroundColor Cyan
Write-Host "Analysis Summary" -ForegroundColor Cyan
Write-Host ("=" * 80) -ForegroundColor Cyan
Write-Host ""

Write-Host ".NET Executables found:    $($dotnetExes.Count) (Use dnSpy)" -ForegroundColor Green
Write-Host "Native Executables found:  $($nativeExes.Count) (Use IDA Pro / Ghidra)" -ForegroundColor Yellow
Write-Host "Priority DLLs found:       $($foundDlls.Count) (Use IDA Pro / Ghidra)" -ForegroundColor Magenta
Write-Host ""

# Create shortcuts file for dnSpy
$dnSpyFile = Join-Path $analysisDir "DNSPY_TARGETS.txt"
@"
dnSpy Analysis Targets
======================

Priority .NET Executables to analyze:

"@ | Out-File -FilePath $dnSpyFile -Encoding UTF8

foreach ($exe in $dotnetExes | Sort-Object Name -Unique) {
    "[$($exe.Name)]" | Out-File -FilePath $dnSpyFile -Append -Encoding UTF8
    "Path: $($exe.FullName)" | Out-File -FilePath $dnSpyFile -Append -Encoding UTF8
    "" | Out-File -FilePath $dnSpyFile -Append -Encoding UTF8
}

Write-Host "[+] Created: $dnSpyFile" -ForegroundColor Green

# Create shortcuts file for IDA/Ghidra
$idaFile = Join-Path $analysisDir "IDA_GHIDRA_TARGETS.txt"
@"
IDA Pro / Ghidra Analysis Targets
==================================

Priority Native Libraries:

"@ | Out-File -FilePath $idaFile -Encoding UTF8

foreach ($dll in $foundDlls | Sort-Object Name -Unique) {
    "[$($dll.Name)]" | Out-File -FilePath $idaFile -Append -Encoding UTF8
    "Path: $($dll.FullName)" | Out-File -FilePath $idaFile -Append -Encoding UTF8
    "MD5:  $(Get-FileHashSafe -Path $dll.FullName)" | Out-File -FilePath $idaFile -Append -Encoding UTF8
    "" | Out-File -FilePath $idaFile -Append -Encoding UTF8
}

"Native Executables:" | Out-File -FilePath $idaFile -Append -Encoding UTF8
"" | Out-File -FilePath $idaFile -Append -Encoding UTF8

foreach ($exe in $nativeExes | Sort-Object Name -Unique | Select-Object -First 5) {
    "[$($exe.Name)]" | Out-File -FilePath $idaFile -Append -Encoding UTF8
    "Path: $($exe.FullName)" | Out-File -FilePath $idaFile -Append -Encoding UTF8
    "MD5:  $(Get-FileHashSafe -Path $exe.FullName)" | Out-File -FilePath $idaFile -Append -Encoding UTF8
    "" | Out-File -FilePath $idaFile -Append -Encoding UTF8
}

Write-Host "[+] Created: $idaFile" -ForegroundColor Green
Write-Host ""

# Recommend next steps
Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 79) -ForegroundColor Cyan
Write-Host "Recommended Next Steps" -ForegroundColor Cyan
Write-Host ("=" * 80) -ForegroundColor Cyan
Write-Host ""

Write-Host "1. Download and install reverse engineering tools:" -ForegroundColor Yellow
Write-Host "   - dnSpy: https://github.com/dnSpy/dnSpy/releases" -ForegroundColor Gray
Write-Host "   - Ghidra: https://ghidra-sre.org/" -ForegroundColor Gray
Write-Host "   - IDA Pro: https://hex-rays.com/ida-pro/ (Commercial)" -ForegroundColor Gray
Write-Host ""

Write-Host "2. Start with dnSpy (easiest and fastest):" -ForegroundColor Yellow
Write-Host "   - Open SharkFirmwareV2.exe" -ForegroundColor Gray
Write-Host "   - Press Ctrl+Shift+K to search assemblies" -ForegroundColor Gray
Write-Host "   - Search for: 'rtsp', '192.168', 'stream', 'COM', 'Serial'" -ForegroundColor Gray
Write-Host ""

Write-Host "3. Analyze USB_CAM.dll with IDA Pro or Ghidra:" -ForegroundColor Yellow
Write-Host "   - Look for exported functions" -ForegroundColor Gray
Write-Host "   - Search for IP addresses and ports" -ForegroundColor Gray
Write-Host "   - Find socket/network initialization code" -ForegroundColor Gray
Write-Host ""

Write-Host "4. Reference guides created:" -ForegroundColor Yellow
Write-Host "   - REVERSE_ENGINEERING_GUIDE.md (comprehensive guide)" -ForegroundColor Gray
Write-Host "   - camera_finder.py (Python detection script)" -ForegroundColor Gray
Write-Host ""

Write-Host "[*] Analysis files saved to: $analysisDir" -ForegroundColor Green
Write-Host ""
Write-Host "Good luck with your reverse engineering! 🔍" -ForegroundColor Cyan
