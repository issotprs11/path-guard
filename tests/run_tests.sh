#!/usr/bin/env bash
# shellcheck shell=bash
set -uo pipefail

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
guard="$root/path_guard.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failures=0
checks=0

pass() { checks=$((checks + 1)); }
fail() { checks=$((checks + 1)); failures=$((failures + 1)); printf 'FAIL: %s\n' "$*" >&2; }
assert_eq() { _expected=$1; _actual=$2; _label=$3; if [ "$_expected" = "$_actual" ]; then pass; else fail "$_label (expected '$_expected', got '$_actual')"; fi; }
assert_contains() { _needle=$1; _haystack=$2; _label=$3; case "$_haystack" in *"$_needle"*) pass ;; *) fail "$_label (missing '$_needle')" ;; esac; }

mkdir -p "$tmp/a" "$tmp/b" "$tmp/c"

out=$("$guard" --path "$tmp/a:$tmp/b:$tmp/a:$tmp/c" --quiet)
assert_eq "$tmp/a:$tmp/b:$tmp/c" "$out" "dedupe preserves first occurrence"

err=$("$guard" --path "$tmp/a:$tmp/missing" --keep-missing 2>&1 >/dev/null)
status=$?
assert_eq "0" "$status" "missing directory does not fail without check"
assert_contains "missing directory" "$err" "missing directory warning"

out=$("$guard" --path "$tmp/a:$tmp/missing" --drop-missing --quiet)
assert_eq "$tmp/a" "$out" "drop-missing removes missing entries"

"$guard" --path "$tmp/a:$tmp/a" --check --quiet >/dev/null 2>&1
status=$?
assert_eq "1" "$status" "check exits 1 on duplicate"

"$guard" --path "$tmp/a" --check --quiet >/dev/null 2>&1
status=$?
assert_eq "0" "$status" "check exits 0 on clean path"

cat > "$tmp/config.json" <<'JSON'
{"dedupe": false, "warn_missing": false, "drop_missing": false}
JSON
out=$("$guard" --config "$tmp/config.json" --path "$tmp/a:$tmp/a" --quiet)
assert_eq "$tmp/a:$tmp/a" "$out" "config can disable dedupe"

out=$("$guard" --path "$tmp/a" --export --quiet)
assert_contains "export PATH=" "$out" "export mode emits assignment"

if python3 -m json.tool "$root/config/path_guard.json" >/dev/null 2>&1; then
  pass
else
  fail "config JSON parses"
fi

for script in "$root/path_guard.sh" "$root/tests/run_tests.sh" "$root/profile.d/path_guard.sh"; do
  if bash -n "$script" 2>/dev/null; then
    pass
  else
    fail "bash -n $script"
  fi
done

if [ "$failures" -eq 0 ]; then
  printf 'ok %d checks\n' "$checks"
  exit 0
fi
printf '%d of %d checks failed\n' "$failures" "$checks" >&2
exit 1
