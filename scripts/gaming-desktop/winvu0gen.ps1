# winvu0gen.ps1 [-Rec DIR] [-Out DIR]: build vurecomp (clang-cl via vcvars, this process only) from the
# Windows tree and compile the VU0 programs recorded with PS2_VU0_RECORD into C++ in -Out.
# Recordings and generated code embed game micro-code: they stay on this machine, never in git.
param([string]$Rec = '', [string]$Out = '')
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
if (-not $Rec) { $Rec = "$DL\win\vu0rec" }; if (-not $Out) { $Out = "$DL\win\gen-vu0" }
$D = "$DL\win"; $S = "$D\src"; $T = "$D\tools"; $B = "$D\tools-vu0"
New-Item -ItemType Directory -Force $B, $Out | Out-Null
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
foreach ($l in (cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>&1 && set")) { if ($l -match '^([^=]+)=(.*)$') { Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2] } }
$env:PATH = "$T\llvm\bin;$env:PATH"
clang-cl /nologo /std:c++latest /O2 /EHsc /I "$S\runtime\include" "$S\recomp\vurecomp.cpp" /Fe"$B\vurecomp.exe" /Fo"$B\\" 2>&1 | Select-Object -First 20
if ($LASTEXITCODE) { throw "vurecomp build failed" }
& "$B\vurecomp.exe" --vu0 $Rec $Out
