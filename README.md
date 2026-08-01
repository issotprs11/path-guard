# path-guard

PATH Guard is a small shell entry for `.profile` that removes duplicate PATH entries and reports directories that no longer exist. It is intentionally limited to Bash and JSON so the behavior can be inspected without a package manager.

## Quick start

```bash
git clone https://github.com/issotprs11/path-guard.git
cd path-guard
./path_guard.sh --path "/usr/local/bin:/usr/bin:/usr/local/bin:/opt/missing"
```

The command prints a normalized PATH on stdout and warnings on stderr:

```text
path_guard: duplicate PATH entry: /usr/local/bin
path_guard: missing directory: /opt/missing
/usr/local/bin:/usr/bin
```

## Behavior

- Entries are split on `:`.
- The first occurrence of a directory is kept.
- Duplicate entries are reported unless `--quiet` is used.
- Missing directories are reported by default.
- `--drop-missing` removes missing directories from the result.
- `--check` returns exit code 1 when duplicates, empty entries, or missing directories are found.
- `--export` writes an `export PATH=...` assignment instead of a bare value.

## Options

| Option | Effect |
| --- | --- |
| `--path VALUE` | Use VALUE instead of the current PATH. |
| `--config FILE` | Read booleans from a JSON config file. |
| `--dedupe` / `--no-dedupe` | Enable or disable duplicate removal. |
| `--warn-missing` / `--no-warn-missing` | Enable or disable missing-directory warnings. |
| `--drop-missing` / `--keep-missing` | Remove or retain missing directories. |
| `--check` | Exit 1 when the PATH needs attention. |
| `--export` | Print an export statement. |
| `--quiet` | Suppress warnings. |
| `--help` | Show usage. |

Exit codes: `0` for success, `1` for `--check` findings, and `2` for invalid arguments or unreadable config.

## Configuration

The default file is `config/path_guard.json`:

```json
{
  "dedupe": true,
  "warn_missing": true,
  "drop_missing": false
}
```

Command-line flags override values from the config file. Unknown keys are ignored, which keeps the file forward-compatible.

## Profile entry

Source the snippet from `~/.profile` after placing the repository at `~/.local/share/path-guard`:

```bash
. "$HOME/.local/share/path-guard/profile.d/path_guard.sh"
```

The snippet calls `path_guard.sh --quiet` and only replaces PATH when the command returns a non-empty value.

## Development and tests

```bash
bash tests/run_tests.sh
```

The test harness checks duplicate removal, missing-directory warnings, `--drop-missing`, `--check` exit codes, config precedence, JSON syntax, and shell syntax.

## Limitations

PATH Guard uses Bash associative arrays, so it requires Bash 4 or newer. It does not resolve symlinks, rewrite Windows paths, or edit shell startup files. The config parser reads flat boolean keys only; use command-line flags for one-off changes.

## License

MIT. See `LICENSE`.
