# winapply.ps1 -Patch NAME: apply one extra patch from scripts\patches (if not yet applied) to the Windows tree and relink.
param([string]$Patch)
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
$D = "$DL\win"; $S = "$D\src"; $T = "$D\tools"; $P = "$DL\scripts\patches\$Patch"
git -C $S apply --reverse --check $P 2>$null
if ($LASTEXITCODE) { git -C $S apply $P; if ($LASTEXITCODE) { throw "apply $Patch" }; Write-Host "applied $Patch" } else { Write-Host "already applied $Patch" }
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
foreach ($l in (cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>&1 && set")) { if ($l -match '^([^=]+)=(.*)$') { Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2] } }
$env:PATH = "$T\llvm\bin;$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja;$env:PATH"
ninja -C "$S\build\native-deadlocked" ps2run *> "$D\ninja-apply.log"; $rc = $LASTEXITCODE
Get-Content "$D\ninja-apply.log" | Select-String -Pattern 'error' | Select-Object -First 15 | ForEach-Object { $_.Line }
Write-Host "ninja $rc"
