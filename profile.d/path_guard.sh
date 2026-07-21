# shellcheck shell=bash
# Source this file from ~/.profile after installing PATH Guard.
# PATH_GUARD_BIN can point at a different checkout.
_path_guard_bin=${PATH_GUARD_BIN:-"$HOME/.local/share/path-guard/path_guard.sh"}
if [ -x "$_path_guard_bin" ]; then
  _path_guard_result=$("$_path_guard_bin" --path "${PATH-}" --quiet 2>/dev/null)
  if [ -n "$_path_guard_result" ]; then
    PATH=$_path_guard_result
    export PATH
  fi
  unset _path_guard_result
fi
unset _path_guard_bin
