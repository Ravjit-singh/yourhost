$ErrorActionPreference = "Stop"
$InstallDir = Join-Path $env:USERPROFILE "YourHost"
$BundleUrl  = "https://github.com/Ravjit-singh/yourhost/releases/latest/download/yourhost-bundle.zip"

Write-Host ">>> YourHost Unified Installer (Windows) <<<" -ForegroundColor Cyan

function Refresh-Path {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                [System.Environment]::GetEnvironmentVariable("Path", "User")
}

# 1. Install Node.js LTS if missing
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host "[1/4] Installing Node.js LTS via winget..." -ForegroundColor Yellow
        winget install OpenJS.NodeJS.LTS --silent --accept-package-agreements --accept-source-agreements
        Refresh-Path
    }
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
        Write-Host "Node.js is required. Download LTS from https://nodejs.org/ then re-run this command." -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "[1/4] Node.js found ($(node -v))." -ForegroundColor Green
}

# 2. Download & extract bundle (safe on upgrades: does not touch worlds/ or sync_auth.json)
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
$ZipPath = Join-Path $InstallDir "yourhost-bundle.zip"

Write-Host "[2/4] Downloading latest YourHost release..." -ForegroundColor Yellow
Invoke-WebRequest -Uri $BundleUrl -OutFile $ZipPath -UseBasicParsing
Expand-Archive -Path $ZipPath -DestinationPath $InstallDir -Force
Remove-Item $ZipPath -Force

# 3. Install Node dependencies
Write-Host "[3/4] Installing server dependencies..." -ForegroundColor Yellow
Push-Location $InstallDir
if (-not (Test-Path "package.json")) { npm init -y | Out-Null }
npm install --omit=dev --no-audit --no-fund
Pop-Location

# 4. Create launcher & Desktop shortcut + optional Firewall rules
Write-Host "[4/4] Creating launchers..." -ForegroundColor Yellow
$Launcher = Join-Path $InstallDir "start-yourhost.cmd"
@"
@echo off
title YourHost Server
cd /d "$InstallDir"
echo Starting YourHost Dashboard on http://localhost:3005 ...
start "" "http://localhost:3005"
node server.js
pause
"@ | Set-Content -Path $Launcher -Encoding ASCII

# Add a 'yourhost' command to user profile bin if desired
$BinDir = Join-Path $env:USERPROFILE ".local\bin"
New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
Copy-Item $Launcher (Join-Path $BinDir "yourhost.cmd") -Force

try {
    $Shell = New-Object -ComObject WScript.Shell
    $Shortcut = $Shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath("Desktop")) "YourHost.lnk"))
    $Shortcut.TargetPath = $Launcher
    $Shortcut.WorkingDirectory = $InstallDir
    $Shortcut.Save()
} catch {}

try {
    New-NetFirewallRule -DisplayName "YourHost Bedrock UDP" -Direction Inbound -Protocol UDP -LocalPort 19132 -Action Allow -ErrorAction Stop | Out-Null
    New-NetFirewallRule -DisplayName "YourHost Dashboard TCP" -Direction Inbound -Protocol TCP -LocalPort 3005 -Action Allow -ErrorAction Stop | Out-Null
} catch {}

Write-Host "`n>>> YourHost is ready! <<<" -ForegroundColor Green
Write-Host "Install folder : $InstallDir"
Write-Host "Launch anytime : Double-click 'YourHost' on your Desktop or run:" -ForegroundColor White
Write-Host "                 $Launcher" -ForegroundColor Cyan
