# winplay.ps1 -Tag T [-Frames 8000] [-Every 150] [-Env 'A=1','B=2'] [-Script FILE]: cold boot of the Windows ps2run.exe driven by the scripted
# gameplay input in ...\Deadlocked\play-script.txt (menu path, then a 600-frame move/look/jump/fire loop), screenshots every
# -Every frames into ...\win\shots\T (single-thread mode, as frames-dir implies). PS2_INTERP=1 so unseen code does not halt.
param([string]$Tag = 'p1', [int]$Frames = 8000, [int]$Every = 150, [string[]]$Env = @(), [string]$Script = '')
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
if (-not $Script) { $Script = "$DL\play-script.txt" }
$D = "$DL\win"; $Exe = "$D\src\build\native-deadlocked\ps2run.exe"
if (-not $env:DEADLOCKED_ISO) { throw 'Set DEADLOCKED_ISO to the path of your own disc image' }; $Iso = $env:DEADLOCKED_ISO
$Shots = "$D\shots\$Tag"; Remove-Item -Recurse -Force $Shots -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $Shots | Out-Null
Remove-Item "$D\play-$Tag.ps2" -ErrorAction SilentlyContinue
$env:PS2_INTERP = '1'
$Env = @($Env | ForEach-Object { $_ -split ',(?=[A-Z0-9_]+=)' })
foreach ($e in $Env) { $k, $v = $e -split '=', 2; Set-Item -Path "Env:$k" -Value $v }
$tokens = (Get-Content $Script -Raw).Trim() -split '\s+'
$argv = @("$D\game\core.elf", '--disc', $Iso, '--memcard', "$D\play-$Tag.ps2", '--misses', "$D\misses-$Tag.txt", '--frames', "$Frames", '--frames-dir', $Shots, '--frame-every', "$Every") + $tokens
$log = "$D\play-$Tag.log"
$p = Start-Process -FilePath $Exe -ArgumentList ($argv | ForEach-Object { if ($_ -match ' ') { "`"$_`"" } else { $_ } }) -NoNewWindow -PassThru -RedirectStandardError $log -RedirectStandardOutput "$D\play-$Tag.out"
if (-not $p.WaitForExit(840000)) { Stop-Process -Id $p.Id; Write-Host "killed own ps2run $($p.Id) after 14 min" }
Write-Host "exit $($p.ExitCode)"
Select-String -Path $log -Pattern '^\[(gpu|ee|vu0)\]|did not end|differ' | Select-Object -First 20 | ForEach-Object { $_.Line.Substring(0, [Math]::Min(230, $_.Line.Length)) }
