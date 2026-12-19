# winstate.ps1 -Tag T -Mode save|load [-SaveAt 4300] [-Frames 4710] [-From 4400] [-PressUntil F (drop presses from F on)] [-Env 'A=1',...]
# save: cold boot like winrun.ps1 plus --save-state SaveAt:win\states\s-SaveAt.state.
# load: --load-state of that file with the same presses and frame count, relative to the snapshot (main.cpp counts them on from it).
# PS2_VU1_PROF + PS2_TIME cover From..From+300 (absolute frames) both ways. States, logs and frames stay private in ...\Deadlocked\win.
param([string]$Tag = 's1', [string]$Mode = 'save', [int]$SaveAt = 4300, [int]$Frames = 4710, [int]$From = 4400, [int]$PressUntil = 999999, [string[]]$Env = @())
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
$D = "$DL\win"; $Exe = "$D\src\build\native-deadlocked\ps2run.exe"
if (-not $env:DEADLOCKED_ISO) { throw 'Set DEADLOCKED_ISO to the path of your own disc image' }; $Iso = $env:DEADLOCKED_ISO
$St = "$D\states"; New-Item -ItemType Directory -Force $St | Out-Null; $State = "$St\s-$SaveAt.state"
$Shots = "$D\shots\$Tag"; Remove-Item -Recurse -Force $Shots -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $Shots | Out-Null
$presses = @(@(1900,'start'),@(2200,'cross'),@(2500,'cross'),@(2800,'cross'),@(3100,'right'),@(3250,'cross'),@(3500,'cross'))
for ($f = 3700; $f -lt $Frames; $f += 200) { $presses += ,@($f,'start') }
$base = if ($Mode -eq 'load') { $SaveAt } else { 0 }
$a = @(); foreach ($p in $presses) { if ($p[0] -gt $base -and $p[0] -lt $PressUntil) { $a += @('--press', "$($p[0] - $base):$($p[1])") } }
$env:PS2_VU1_PROF = "$From,300"; $env:PS2_TIME = "$From,300"
$Env = @($Env | ForEach-Object { $_ -split ',(?=[A-Z0-9_]+=)' })
foreach ($e in $Env) { $k, $v = $e -split '=', 2; Set-Item -Path "Env:$k" -Value $v }
if ($Mode -eq 'save') { Remove-Item "$D\run-$Tag.ps2" -ErrorAction SilentlyContinue; $a += @('--save-state', "${SaveAt}:$State"); Copy-Item -ErrorAction SilentlyContinue "$D\run-$Tag.ps2" "$St\mc-$SaveAt.ps2" }
$mc = "$D\run-$Tag.ps2"; if ($Mode -eq 'load') { Copy-Item "$St\mc-$SaveAt.ps2" $mc -ErrorAction SilentlyContinue; $a += @('--load-state', $State) }
$argv = @("$D\game\core.elf", '--disc', $Iso, '--memcard', $mc, '--frames', "$($Frames - $base)", '--frames-dir', $Shots, '--frame-every', '150') + $a
$log = "$D\run-$Tag.log"
$p = Start-Process -FilePath $Exe -ArgumentList ($argv | ForEach-Object { if ($_ -match ' ') { "`"$_`"" } else { $_ } }) -NoNewWindow -PassThru -RedirectStandardError $log -RedirectStandardOutput "$D\run-$Tag.out"
if (-not $p.WaitForExit(840000)) { Stop-Process -Id $p.Id; Write-Host "killed own ps2run $($p.Id) after 14 min" }
Write-Host "exit $($p.ExitCode)"
if ($Mode -eq 'save') { Copy-Item $mc "$St\mc-$SaveAt.ps2" -ErrorAction SilentlyContinue }
Select-String -Path $log -Pattern '^\[(time|vu1-prof|state)\]|did not end|state' | Select-Object -First 30 | ForEach-Object { $_.Line.Substring(0, [Math]::Min(230, $_.Line.Length)) }
