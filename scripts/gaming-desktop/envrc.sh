export PATH=$HOME/deadlocked/tools/env/bin:$PATH
export MAMBA_ROOT_PREFIX=$HOME/deadlocked/tools/mamba

# DL_WIN: the Windows-side Deadlocked folder as seen from WSL (= %USERPROFILE%\Deadlocked).
# Set DL_WIN yourself to override; otherwise it is derived from the Windows user profile.
if [ -z "${DL_WIN:-}" ]; then
  _dlwp=$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')
  case "$_dlwp" in
    [A-Za-z]:\\*) DL_WIN=$(wslpath -u "$_dlwp")/Deadlocked ;;
    *) echo "envrc.sh: cannot find the Windows user profile; set DL_WIN to the WSL path of %USERPROFILE%\\Deadlocked" >&2; return 1 2>/dev/null || exit 1 ;;
  esac
  unset _dlwp
fi
export DL_WIN
