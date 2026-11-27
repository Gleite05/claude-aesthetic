# Tira o vidro: desliga-o (o Claude volta a ficar opaco), deixa de arrancar com o Windows e apaga a cópia instalada.
#   powershell -ExecutionPolicy Bypass -File .\vidro\desinstalar.ps1
$dest = Join-Path $env:LOCALAPPDATA 'claude-aesthetic'
$script = Join-Path $dest 'vidro.ps1'

if (Test-Path $script) {
  powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $script -Parar
}

Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'ClaudeAestheticVidro' -ErrorAction SilentlyContinue

if (Test-Path $dest) {
  Remove-Item $dest -Recurse -Force
}

Write-Host 'Vidro removido. O Claude voltou a ficar opaco.'
