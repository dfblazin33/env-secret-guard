# env-secret-guard

A pre-commit guard for small dotfile repos. It reads staged text files, looks for secret-shaped assignments, and stops the commit before the value leaves your machine.

## Quick start

```sh
cp hooks/pre-commit .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
```

Run the hook by hand:

```sh
SECRET_GUARD_ALLOW="example,dummy" hooks/pre-commit
```

The hook scans files returned by `git diff --cached --name-only`. It does not scan unstaged work.

## Options

| Name | Kind | Default | Behavior |
| --- | --- | --- | --- |
| `SECRET_GUARD_MODE` | env | `block` | `block` exits 1 on a finding; `warn` prints findings and exits 0. |
| `SECRET_GUARD_ALLOW` | env | empty | Comma-separated lowercase words. A line containing one is skipped. |
| `--help` | flag | off | Prints the short usage text and exits 0. |
| `--version` | flag | off | Prints `secret-guard 0.1.0` and exits 0. |
| `--staged` | flag | on | Accepted for wrappers; the hook always reads the index. |

Exit codes:

| Code | Meaning |
| --- | --- |
| `0` | No findings, or mode is `warn`. |
| `1` | A staged file matched a secret pattern. |
| `2` | The hook ran outside a Git work tree. |

## Sample run

Staged file:

```text
# .env
api_key = "aaaaaaaaaaaaaaaa"
DEBUG = true
```

Hook output:

```text
.env:2: generic_assignment
secret-guard: blocked commit; remove or allow the listed values
```

With `SECRET_GUARD_ALLOW=example` on a line such as `api_key = example-value`, the line is skipped.

## Tests

```sh
tests/run-tests.sh
```

The tests use temporary files and call the scanner functions directly, so they do not touch your real index.

## Limits

The patterns are intentionally small: AWS-style access key ids, private key headers, Slack-style tokens, and long `key = value` assignments. This is a guard rail, not a full secret scanner. Keep real values out of the repository and rotate anything that was committed by mistake.
