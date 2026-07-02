#!/usr/bin/env bash
# shellcheck shell=bash
set -uo pipefail

usage() {
  cat <<'EOF'
Usage: path_guard.sh [options]

Normalize a PATH value by removing duplicate entries and reporting
directories that do not exist.

Options:
  --path VALUE          PATH value to inspect (default: current PATH)
  --config FILE         JSON config file
  --dedupe              Remove duplicate entries (default)
  --no-dedupe           Keep duplicate entries
  --warn-missing        Warn about missing directories (default)
  --no-warn-missing     Do not warn about missing directories
  --drop-missing        Remove missing directories
  --keep-missing        Keep missing directories (default)
  --check               Exit 1 when duplicates or missing directories exist
  --export              Print an export PATH=... assignment
  --quiet               Suppress warnings
  -h, --help            Show this help
EOF
}

warn() {
  if [ "$quiet" -eq 1 ]; then
    return 0
  fi
  printf 'path_guard: %s\n' "$*" >&2
}

json_bool() {
  _key=$1
  _file=$2
  _fallback=$3
  _line=
  if [ -f "$_file" ]; then
    _line=$(grep -F "$_key" "$_file" 2>/dev/null | head -n 1)
  fi
  case "$_line" in
    *true*) printf '1' ;;
    *false*) printf '0' ;;
    *) printf '%s' "$_fallback" ;;
  esac
}

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
default_config="$script_dir/config/path_guard.json"

dedupe=1
warn_missing=1
drop_missing=0
check=0
quiet=0
export_mode=0
path_value=${PATH-}
config_file=
cli_dedupe=
cli_warn_missing=
cli_drop_missing=

while [ $# -gt 0 ]; do
  case "$1" in
    --config)
      if [ $# -lt 2 ]; then printf 'path_guard: --config needs a value\n' >&2; exit 2; fi
      config_file=$2
      shift 2
      ;;
    --path)
      if [ $# -lt 2 ]; then printf 'path_guard: --path needs a value\n' >&2; exit 2; fi
      path_value=$2
      shift 2
      ;;
    --dedupe) cli_dedupe=1; shift ;;
    --no-dedupe) cli_dedupe=0; shift ;;
    --warn-missing) cli_warn_missing=1; shift ;;
    --no-warn-missing) cli_warn_missing=0; shift ;;
    --drop-missing) cli_drop_missing=1; shift ;;
    --keep-missing) cli_drop_missing=0; shift ;;
    --check) check=1; shift ;;
    --export) export_mode=1; shift ;;
    --quiet) quiet=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *)
      printf 'path_guard: unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if [ -z "$config_file" ] && [ -f "$default_config" ]; then
  config_file=$default_config
fi

if [ -n "$config_file" ]; then
  if [ ! -f "$config_file" ]; then
    printf 'path_guard: config not found: %s\n' "$config_file" >&2
    exit 2
  fi
  dedupe=$(json_bool dedupe "$config_file" "$dedupe")
  warn_missing=$(json_bool warn_missing "$config_file" "$warn_missing")
  drop_missing=$(json_bool drop_missing "$config_file" "$drop_missing")
fi

if [ -n "$cli_dedupe" ]; then dedupe=$cli_dedupe; fi
if [ -n "$cli_warn_missing" ]; then warn_missing=$cli_warn_missing; fi
if [ -n "$cli_drop_missing" ]; then drop_missing=$cli_drop_missing; fi

entries=()
_rest=$path_value
while :; do
  case "$_rest" in
    *:*) _entry=${_rest%%:*}; _rest=${_rest#*:} ;;
    *) _entry=$_rest; _rest= ;;
  esac
  entries+=("$_entry")
  if [ -z "$_rest" ]; then
    break
  fi
done

declare -A seen=()
new_path=
issues=0

append_path() {
  if [ -z "$new_path" ]; then
    new_path=$1
  else
    new_path="$new_path:$1"
  fi
}

for entry in "${entries[@]}"; do
  if [ -z "$entry" ]; then
    warn "empty PATH entry"
    issues=1
    continue
  fi
  if [ "${seen[$entry]+yes}" = "yes" ]; then
    warn "duplicate PATH entry: $entry"
    issues=1
    if [ "$dedupe" -eq 1 ]; then
      continue
    fi
  else
    seen[$entry]=1
  fi
  if [ ! -d "$entry" ]; then
    if [ "$warn_missing" -eq 1 ]; then
      warn "missing directory: $entry"
    fi
    issues=1
    if [ "$drop_missing" -eq 1 ]; then
      continue
    fi
  fi
  append_path "$entry"
done

if [ "$export_mode" -eq 1 ]; then
  printf 'export PATH=%q\n' "$new_path"
else
  printf '%s\n' "$new_path"
fi

if [ "$check" -eq 1 ] && [ "$issues" -eq 1 ]; then
  exit 1
fi
exit 0
