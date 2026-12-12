$scriptsDir = "$env:USERPROFILE\Scripts"
New-Item -ItemType Directory -Force -Path $scriptsDir | Out-Null
Copy-Item "$PSScriptRoot\PowerProfileSwitcher.ps1" "$scriptsDir\PowerProfileSwitcher.ps1" -Force

$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut("$env:USERPROFILE\Desktop\Power Profile Switcher.lnk")
$s.TargetPath = "powershell.exe"
$s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptsDir\PowerProfileSwitcher.ps1`""
$s.IconLocation = "powercpl.dll,0"
$s.Save()

Write-Host "Installed! Check your Desktop for 'Power Profile Switcher'." -ForegroundColor Green
