# winrun.ps1 -Tag T [-Frames 4750] [-From 4400] [-Env 'A=1','B=2']: cold boot of the Windows ps2run.exe (real GPU),
# same menu presses as b2cold.sh, PS2_VU1_PROF + PS2_TIME over From..From+300. Log and frames stay in ...\Deadlocked\win.
param([string]$Tag = 'w1', [int]$Frames = 4750, [int]$From = 4400, [string[]]$Env = @())
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
$D = "$DL\win"; $Exe = "$D\src\build\native-deadlocked\ps2run.exe"
if (-not $env:DEADLOCKED_ISO) { throw 'Set DEADLOCKED_ISO to the path of your own disc image' }; $Iso = $env:DEADLOCKED_ISO
$Shots = "$D\shots\$Tag"; Remove-Item -Recurse -Force $Shots -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $Shots | Out-Null
Remove-Item "$D\run.ps2" -ErrorAction SilentlyContinue
$a = @('--press','1900:start','--press','2200:cross','--press','2500:cross','--press','2800:cross','--press','3100:right','--press','3250:cross','--press','3500:cross')
for ($f = 3700; $f -lt $Frames; $f += 200) { $a += @('--press', "${f}:start") }
$env:PS2_VU1_PROF = "$From,300"; $env:PS2_TIME = "$From,300"
# -File passes 'A=1','B=2' as one string: split before each KEY=.
$Env = @($Env | ForEach-Object { $_ -split ',(?=[A-Z0-9_]+=)' })
foreach ($e in $Env) { $k, $v = $e -split '=', 2; Set-Item -Path "Env:$k" -Value $v }
$argv = @("$D\game\core.elf", '--disc', $Iso, '--memcard', "$D\run.ps2", '--frames', "$Frames", '--frames-dir', $Shots, '--frame-every', '150') + $a
$log = "$D\run-$Tag.log"
$p = Start-Process -FilePath $Exe -ArgumentList ($argv | ForEach-Object { if ($_ -match ' ') { "`"$_`"" } else { $_ } }) -NoNewWindow -PassThru -RedirectStandardError $log -RedirectStandardOutput "$D\run-$Tag.out"
if (-not $p.WaitForExit(840000)) { Stop-Process -Id $p.Id; Write-Host "killed own ps2run $($p.Id) after 14 min" }
Write-Host "exit $($p.ExitCode)"
Select-String -Path $log -Pattern '^\[(gpu|time|vu1-prof|ee)\]|did not end' | Select-Object -First 30 | ForEach-Object { $_.Line.Substring(0, [Math]::Min(230, $_.Line.Length)) }
