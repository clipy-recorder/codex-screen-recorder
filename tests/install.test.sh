#!/usr/bin/env bash
# shellcheck disable=SC2016,SC2034  # conditions are single-quoted on purpose: check() evals them
# Tests for install.sh. Runs it against stub `node`, `npx` and `codex`
# commands that only log how they were called, so nothing is installed.
#
#   bash tests/install.test.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$ROOT/install.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0

# make_stubs <dir> <node-version> [codex=yes|no]
make_stubs() {
  local dir="$1" node_version="$2" with_codex="${3:-yes}"
  mkdir -p "$dir"
  cat >"$dir/node" <<EOF
#!/usr/bin/env bash
[ "\$1" = "--version" ] && echo "$node_version"
EOF
  cat >"$dir/npx" <<'EOF'
#!/usr/bin/env bash
echo "npx $*" >>"$CALLS"
EOF
  if [ "$with_codex" = "yes" ]; then
    cat >"$dir/codex" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = "--version" ]; then echo "codex-cli 0.98.0"; exit 0; fi
echo "codex $*" >>"$CALLS"
EOF
  fi
  chmod +x "$dir"/*
}

run_installer() {
  local stubs="$1"; shift
  CALLS="$WORK/calls.$RANDOM"
  : >"$CALLS"
  set +e
  OUT="$(env -i HOME="$WORK" CALLS="$CALLS" PATH="$stubs:/usr/bin:/bin" bash "$INSTALLER" "$@" </dev/null 2>&1)"
  CODE=$?
  set -e
}

check() {
  local name="$1" cond="$2"
  if eval "$cond"; then
    PASS=$((PASS + 1)); printf 'ok   %s\n' "$name"
  else
    FAIL=$((FAIL + 1)); printf 'FAIL %s\n     condition: %s\n' "$name" "$cond"
    printf '     output:\n%s\n' "$OUT" | sed 's/^/       /'
    printf '     calls:\n%s\n' "$(cat "$CALLS")" | sed 's/^/       /'
  fi
}

GOOD="$WORK/good"; make_stubs "$GOOD" "v22.11.0"
OLD="$WORK/old"; make_stubs "$OLD" "v18.16.1"
EXACT="$WORK/exact"; make_stubs "$EXACT" "v18.17.0"
NOCODEX="$WORK/nocodex"; make_stubs "$NOCODEX" "v22.11.0" no

run_installer "$GOOD"
check "default mode exits 0" '[ "$CODE" -eq 0 ]'
check "default mode runs clipy setup codex" 'grep -qx "npx -y @clipy/cli@latest setup codex" "$CALLS"'
check "default mode runs exactly one command" '[ "$(wc -l <"$CALLS" | tr -d " ")" -eq 1 ]'
check "default mode leaves MCP registration to clipy setup" '! grep -q "^codex mcp" "$CALLS"'
check "default mode points to the app download" 'grep -q "clipy.online/download" <<<"$OUT"'
check "default mode shows the Codex version" 'grep -q "codex-cli 0.98.0" <<<"$OUT"'

run_installer "$GOOD" --skill-only
check "--skill-only exits 0" '[ "$CODE" -eq 0 ]'
check "--skill-only installs the Codex skill" 'grep -qx "npx -y @clipy/cli@latest agents install codex" "$CALLS"'
check "--skill-only never signs in" '! grep -q "setup\|login" "$CALLS"'

run_installer "$NOCODEX" --skill-only
check "--skill-only works without the Codex CLI" '[ "$CODE" -eq 0 ] && grep -qx "npx -y @clipy/cli@latest agents install codex" "$CALLS"'

run_installer "$NOCODEX"
check "default mode refuses without the Codex CLI" '[ "$CODE" -ne 0 ] && grep -q "Codex CLI was not found" <<<"$OUT"'
check "missing Codex CLI suggests --skill-only" 'grep -q -- "--skill-only" <<<"$OUT"'
check "missing Codex CLI installs nothing" '[ ! -s "$CALLS" ]'

run_installer "$GOOD" --dry-run
check "--dry-run prints the setup command" 'grep -q "npx -y @clipy/cli@latest setup codex" <<<"$OUT"'
check "--dry-run runs nothing" '[ ! -s "$CALLS" ]'

run_installer "$GOOD" --skill-only --dry-run
check "--skill-only --dry-run runs nothing" '[ ! -s "$CALLS" ] && grep -q "agents install codex" <<<"$OUT"'

CALLS="$WORK/calls.version"; : >"$CALLS"
set +e
OUT="$(env -i HOME="$WORK" CALLS="$CALLS" CLIPY_CLI_VERSION=0.21.0 PATH="$GOOD:/usr/bin:/bin" bash "$INSTALLER" </dev/null 2>&1)"; CODE=$?
set -e
check "CLIPY_CLI_VERSION pins the CLI" 'grep -qx "npx -y @clipy/cli@0.21.0 setup codex" "$CALLS"'

run_installer "$OLD"
check "old Node.js is refused" '[ "$CODE" -ne 0 ] && grep -q "18.17.0 or later" <<<"$OUT"'
check "old Node.js installs nothing" '[ ! -s "$CALLS" ]'

run_installer "$EXACT"
check "Node.js 18.17.0 exactly is accepted" '[ "$CODE" -eq 0 ]'

run_installer "$GOOD" --bogus
check "unknown flag exits 2" '[ "$CODE" -eq 2 ]'

run_installer "$GOOD" --help
check "--help exits 0 and shows usage" '[ "$CODE" -eq 0 ] && grep -q "Usage: install.sh" <<<"$OUT"'

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
