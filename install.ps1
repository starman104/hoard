# hoard installer for Windows (PowerShell 5.1+ / 7).
#   irm https://raw.githubusercontent.com/starman104/hoard/main/install.ps1 | iex
# Uninstall:  & ([scriptblock]::Create((irm .../install.ps1))) -Uninstall
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$Repo   = if ($env:HOARD_REPO)   { $env:HOARD_REPO }   else { 'starman104/hoard' }
$Branch = if ($env:HOARD_BRANCH) { $env:HOARD_BRANCH } else { 'main' }
$Raw    = "https://raw.githubusercontent.com/$Repo/$Branch"
$App    = Join-Path $env:LOCALAPPDATA 'hoard'
$Bin    = Join-Path $App 'bin'

function Fail($m) { Write-Host "hoard installer: $m" -ForegroundColor Red; throw $m }

function Remove-FromUserPath($dir) {
    $cur = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($cur) {
        $new = ($cur -split ';' | Where-Object { $_ -and ($_.TrimEnd('\') -ne $dir.TrimEnd('\')) }) -join ';'
        [Environment]::SetEnvironmentVariable('Path', $new, 'User')
    }
}

if ($Uninstall) {
    if (Test-Path $App) { Remove-Item -Recurse -Force $App }
    Remove-FromUserPath $Bin
    Write-Host 'hoard removed. (Saved login + last folder, if any, are in %USERPROFILE%\.config\hoard.)'
    return
}

# ---- 1. Python 3.10+
$py = $null
$tries = @(@('py', '-3'), @('python'), @('python3'))
foreach ($t in $tries) {
    if (-not (Get-Command $t[0] -ErrorAction SilentlyContinue)) { continue }
    try {
        $extra = @(); if ($t.Count -gt 1) { $extra = $t[1..($t.Count - 1)] }
        & $t[0] @extra -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" 2>$null
        if ($LASTEXITCODE -eq 0) { $py = $t; break }
    } catch { }
}
if (-not $py) {
    Fail "need Python 3.10 or newer. Install it with:`n    winget install Python.Python.3.13`nthen open a NEW terminal and run this installer again."
}
$pyExe = $py[0]; $pyArgs = @(); if ($py.Count -gt 1) { $pyArgs = $py[1..($py.Count - 1)] }
Write-Host ("Using " + (& $pyExe @pyArgs -V))

# ---- 2. private environment
New-Item -ItemType Directory -Force -Path $App, $Bin | Out-Null
$venv = Join-Path $App 'venv'
$vpy  = Join-Path $venv 'Scripts\python.exe'
if (-not (Test-Path $vpy)) { & $pyExe @pyArgs -m venv $venv; if ($LASTEXITCODE -ne 0) { Fail "couldn't create a virtual environment." } }
Write-Host 'Installing yt-dlp, gallery-dl and ffmpeg helper (a minute or so)...'
& $vpy -m pip install -q --upgrade pip 2>$null | Out-Null
& $vpy -m pip install -q --upgrade yt-dlp gallery-dl imageio-ffmpeg yt-dlp-ejs
if ($LASTEXITCODE -ne 0) { Fail "pip couldn't install the packages - the message above says why." }
& $vpy -m pip install -q --upgrade pywebview 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host "  (skipped the login-window helper; 'hoard --login --paste' still works)" }

# ---- 3. hoard itself
$tmp = Join-Path $App 'hoard.py.new'
if ($env:HOARD_SRC) { Copy-Item $env:HOARD_SRC $tmp -Force }
else {
    try { Invoke-WebRequest -UseBasicParsing "$Raw/hoard" -OutFile $tmp }
    catch { Fail "couldn't download $Raw/hoard (is the repo public?)" }
}
$text = [IO.File]::ReadAllText($tmp)
if (-not $text.StartsWith('#!')) { Fail "downloaded file doesn't look like hoard" }
$text = $text.Replace('starman104/hoard', $Repo)
[IO.File]::WriteAllText((Join-Path $App 'hoard.py'), $text, (New-Object Text.UTF8Encoding($false)))
Remove-Item $tmp -Force

$cmd = @('@echo off', 'set PYTHONUTF8=1', '"%~dp0..\venv\Scripts\python.exe" "%~dp0..\hoard.py" %*') -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Bin 'hoard.cmd'), $cmd, (New-Object Text.ASCIIEncoding))

# ---- 4. make 'hoard' work from any folder (user PATH, once)
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$parts = @(); if ($userPath) { $parts = $userPath -split ';' | Where-Object { $_ } }
if (-not ($parts | Where-Object { $_.TrimEnd('\') -eq $Bin.TrimEnd('\') })) {
    [Environment]::SetEnvironmentVariable('Path', (($parts + $Bin) -join ';'), 'User')
    Write-Host "  added $Bin to your PATH"
}
$env:Path = "$env:Path;$Bin"

Write-Host ''
Write-Host 'hoard is installed.'
Write-Host 'Open a NEW PowerShell / Terminal window and then, from any folder:'
Write-Host '    hoard "https://youtu.be/..."        hoard --help        hoard --doctor'
Write-Host '(In PowerShell and cmd, put links that contain & in quotes - or copy the link and just run: hoard)'
