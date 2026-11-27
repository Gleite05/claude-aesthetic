# Instala o vidro real atrás do Claude Desktop (Windows 11):
# copia o vidro.ps1 para %LOCALAPPDATA%\claude-aesthetic, põe-no a arrancar quando entras no Windows e liga-o já.
#   powershell -ExecutionPolicy Bypass -File .\vidro\instalar.ps1
#   powershell -ExecutionPolicy Bypass -File .\vidro\instalar.ps1 -Alpha 200 -AlphaFundo 160   (mais vidro)
param(
  [ValidateRange(120, 254)][int]$Alpha = 215,
  [ValidateRange(120, 254)][int]$AlphaFundo = 170
)

$ErrorActionPreference = 'Stop'
$dest = Join-Path $env:LOCALAPPDATA 'claude-aesthetic'
New-Item -ItemType Directory -Force $dest | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'vidro.ps1') (Join-Path $dest 'vidro.ps1') -Force

$script = Join-Path $dest 'vidro.ps1'
$command = "powershell.exe -NoProfile -WindowStyle Hidden -STA -ExecutionPolicy Bypass -File `"$script`" -Alpha $Alpha -AlphaFundo $AlphaFundo"
Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'ClaudeAestheticVidro' -Value $command

Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"", '-Alpha', $Alpha, '-AlphaFundo', $AlphaFundo
Write-Host "Vidro instalado em $dest e ligado. Arranca sozinho quando entrares no Windows."
Write-Host "Para o tirar: powershell -ExecutionPolicy Bypass -File .\vidro\desinstalar.ps1"
