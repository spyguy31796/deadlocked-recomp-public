# winwindow.ps1: turn the Windows tree into a playable window build (patch 0034 + SDL2 VC package in win\tools).
# Reconfigures the existing build with SDL2_DIR (only host files and the gpu surface code recompile), relinks ps2run.exe
# and puts SDL2.dll next to it. Without --window, ps2run.exe still runs headless as before. vcvars for this process only.
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
$D = "$DL\win"; $T = "$D\tools"; $S = "$D\src"; $B = "$S\build\native-deadlocked"
$Sdl = "$T\SDL2-2.32.10"
if (-not (Test-Path $Sdl)) {
    $z = "$T\SDL2-devel-2.32.10-VC.zip"
    Invoke-WebRequest -UseBasicParsing https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-devel-2.32.10-VC.zip -OutFile $z
    Expand-Archive $z -DestinationPath $T -Force
}
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
foreach ($l in (cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>&1 && set")) { if ($l -match '^([^=]+)=(.*)$') { Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2] } }
$env:PATH = "$T\llvm\bin;$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja;$env:PATH"
$ErrorActionPreference = 'Continue'
cmake $B "-DSDL2_DIR=$(("$Sdl\cmake") -replace '\\','/')" *> "$D\cmake-window.log"
if ($LASTEXITCODE) { Get-Content "$D\cmake-window.log" -Tail 20; throw 'cmake failed' }
ninja -C $B ps2run *> "$D\ninja-window.log"; $rc = $LASTEXITCODE
Get-Content "$D\ninja-window.log" | Select-String 'error' | Select-Object -First 10 | ForEach-Object { $_.Line }
Copy-Item "$Sdl\lib\x64\SDL2.dll" $B -Force
"ninja $rc"
