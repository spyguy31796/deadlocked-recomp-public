# winbuild.ps1: B2 ps2run.exe for Windows (headless, wgpu-native on the real GPU), user-level only.
# Everything lands in %USERPROFILE%\Deadlocked\win (private). VS Build Tools are only used (vcvars64 for this
# process); nothing system-wide changes. Generated code is copied from the WSL build (game-derived, stays local).
$ErrorActionPreference = 'Stop'
$DL = if ($env:DEADLOCKED_DIR) { $env:DEADLOCKED_DIR } else { Join-Path $env:USERPROFILE 'Deadlocked' }
$D = "$DL\win"; $S = "$D\src"; $T = "$D\tools"; $P = "$DL\scripts"
$Commit = 'd8a0a452274447b8e1da984bba1a82f7716e3e8f'
$Wsl = if ($env:DEADLOCKED_WSL_SRC) { $env:DEADLOCKED_WSL_SRC } else { '\\wsl.localhost\Ubuntu' + ((& wsl.exe -d Ubuntu -- printenv HOME) -replace '/', '\').Trim() + '\deadlocked\src\ps2-web-recomp' }
if (-not (Test-Path "$S\.git")) {
    git clone -q --no-checkout https://github.com/snuri00/ps2-web-recomp $S
    git -C $S config core.autocrlf false
}
git -C $S checkout -q -f --detach $Commit
git -C $S clean -qfd runtime host recomp
foreach ($p in (Get-ChildItem "$P\patches\*.patch") + (Get-ChildItem "$P\winpatches\*.patch")) {
    git -C $S apply $p.FullName; if ($LASTEXITCODE) { throw "patch $($p.Name) failed" }; Write-Host "applied $($p.Name)"
}
if (-not (Test-Path "$D\gen\table.cpp")) {
    robocopy "$Wsl\generated\deadlocked" "$D\gen" /E /NFL /NDL /NJH /NJS /NP | Out-Null
    New-Item -ItemType Directory -Force "$D\game" | Out-Null
    Copy-Item "$Wsl\games\deadlocked\core.elf" "$D\game\core.elf"
}
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
foreach ($l in (cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul 2>&1 && set")) { if ($l -match '^([^=]+)=(.*)$') { Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2] } }
$env:PATH = "$T\llvm\bin;$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja;$env:PATH"
$B = "$S\build\native-deadlocked"
$ErrorActionPreference = 'Continue'   # native tools write warnings to stderr
cmake -S $S -B $B -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=clang-cl -DCMAKE_CXX_COMPILER=clang-cl -DCMAKE_LINKER=lld-link `
  "-DPS2_WGPU_DIR=$(("$T\wgpu-native") -replace '\\','/')" "-DPS2_GENERATED=$(("$D\gen") -replace '\\','/')" *> "$D\cmake.log"
if ($LASTEXITCODE) { Get-Content "$D\cmake.log" -Tail 30; throw 'cmake failed' }
ninja -C $B ps2run *> "$D\ninja.log"
$rc = $LASTEXITCODE
Get-Content "$D\ninja.log" -Tail 8
if ($rc) { Select-String -Path "$D\ninja.log" -Pattern 'error' | Select-Object -First 15 | ForEach-Object { $_.Line }; throw 'ninja failed' }
Get-Item "$B\ps2run.exe" | Select-Object FullName, Length
