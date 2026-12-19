# winvu.ps1: re-apply only the vu_micro.cpp parts of 0004/0005 in the Windows tree and relink (no full rebuild).
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
$D = "$DL\win"; $S = "$D\src"; $T = "$D\tools"; $P = "$DL\scripts\patches"
git -C $S checkout -q -- runtime/src/vu_micro.cpp
foreach ($n in '0004-vu0-runs-alongside-ee', '0005-vu1-program-profile') { git -C $S apply --include=runtime/src/vu_micro.cpp "$P\$n.patch"; if ($LASTEXITCODE) { throw "apply $n" } }
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
foreach ($l in (cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>&1 && set")) { if ($l -match '^([^=]+)=(.*)$') { Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2] } }
$env:PATH = "$T\llvm\bin;$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja;$env:PATH"
ninja -C "$S\build\native-deadlocked" ps2run *> "$D\ninja-vu.log"; $rc = $LASTEXITCODE
Get-Content "$D\ninja-vu.log" | Select-String -Pattern 'error' | Select-Object -First 15 | ForEach-Object { $_.Line }
Write-Host "ninja $rc"
