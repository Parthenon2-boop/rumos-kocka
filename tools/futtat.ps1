# Godot-parancs futtatása időkorláttal (fejlesztéshez): ha beragad (pl. fordítási hiba miatt nem lép ki),
# a SAJÁT, most indított folyamatot állítja le a PID-je alapján.
#   powershell -File tools\futtat.ps1 -Mp 120 -A "--headless --path . -s res://tests/teszt.gd"
param([int]$Mp = 120, [string]$A = "")
$godot = "$env:USERPROFILE\Downloads\Godot_4.7.2\Godot_v4.7.2-stable_win64_console.exe"
$ki = [IO.Path]::GetTempFileName()
$hiba = [IO.Path]::GetTempFileName()
$p = Start-Process -FilePath $godot -ArgumentList $A -NoNewWindow -PassThru -RedirectStandardOutput $ki -RedirectStandardError $hiba
if (-not $p.WaitForExit($Mp * 1000)) {
	Stop-Process -Id $p.Id -Force
	Write-Output "IDOTULLEPES ($Mp mp) - a folyamat ($($p.Id)) leallitva"
}
Get-Content $ki, $hiba -Encoding UTF8
Remove-Item $ki, $hiba -ErrorAction SilentlyContinue
