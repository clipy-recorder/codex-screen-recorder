#!/usr/bin/env bash
# Codex Screen Recorder: one-command setup for macOS, Linux and WSL.
#
#   curl -fsSL https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.sh | bash
#
# What it does (nothing else):
#   default        runs `npx @clipy/cli setup codex`: signs you in to Clipy,
#                  installs the Clipy skill for Codex and registers the Clipy MCP
#                  server with `codex mcp add clipy`.
#   --skill-only   no account: installs only the Clipy skill for Codex
#                  (`npx @clipy/cli agents install codex`).
#
# Re-running is safe. Read this file before you pipe it to bash; it is short.

set -euo pipefail

CLI_PACKAGE="@clipy/cli@${CLIPY_CLI_VERSION:-latest}"
MIN_NODE="18.17.0"

MODE="setup"
DRY_RUN=0

usage() {
  cat <<'EOF'
Codex Screen Recorder installer

Usage: install.sh [--skill-only] [--dry-run] [--help]

  (no flags)    Set up Clipy for Codex: sign in, skill, MCP server.
  --skill-only  No account. Install only the Clipy skill for Codex.
  --dry-run     Print the commands without running them.
  --help        Show this help.

Environment:
  CLIPY_CLI_VERSION  Version of @clipy/cli to run (default: latest).
  CODEX_HOME         Where Codex keeps its files (default: ~/.codex).

Piping to bash? Pass flags after `bash -s --`, for example:
  curl -fsSL <url>/install.sh | bash -s -- --skill-only
EOF
}

for arg in "$@"; do
  case "$arg" in
    --skill-only) MODE="skill" ;;
    --dry-run) DRY_RUN=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

if [ -t 1 ]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; RESET=$'\033[0m'
else
  BOLD=""; DIM=""; GREEN=""; YELLOW=""; RED=""; RESET=""
fi

say()  { printf '%s\n' "$*"; }
step() { printf '\n%s==>%s %s%s%s\n' "$GREEN" "$RESET" "$BOLD" "$*" "$RESET"; }
warn() { printf '%sWarning:%s %s\n' "$YELLOW" "$RESET" "$*" >&2; }
die()  { printf '%sError:%s %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }

run() {
  printf '%s$ %s%s\n' "$DIM" "$*" "$RESET"
  [ "$DRY_RUN" -eq 1 ] && return 0
  "$@"
}

# Like run, but give the command the terminal as stdin. When this script is
# piped into bash, stdin is the script itself, and an interactive step (the
# Clipy sign-in) would read it instead of your keyboard.
run_interactive() {
  printf '%s$ %s%s\n' "$DIM" "$*" "$RESET"
  [ "$DRY_RUN" -eq 1 ] && return 0
  if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then
    "$@" </dev/tty
  else
    "$@"
  fi
}

# version_ge A B: true when version A >= version B (dotted numbers).
version_ge() {
  local IFS=.
  local -a a b
  read -r -a a <<<"${1#v}"
  read -r -a b <<<"${2#v}"
  local i
  for i in 0 1 2; do
    local x=${a[i]:-0} y=${b[i]:-0}
    x=${x%%[^0-9]*}; y=${y%%[^0-9]*}
    if ((10#${x:-0} > 10#${y:-0})); then return 0; fi
    if ((10#${x:-0} < 10#${y:-0})); then return 1; fi
  done
  return 0
}

detect_os() {
  case "$(uname -s)" in
    Darwin) echo "macos" ;;
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null; then echo "wsl"; else echo "linux"; fi ;;
    MINGW* | MSYS* | CYGWIN*) echo "windows" ;;
    *) echo "other" ;;
  esac
}

say "${BOLD}Codex Screen Recorder${RESET} ${DIM}(powered by Clipy, https://github.com/clipy-recorder/clipy)${RESET}"

OS="$(detect_os)"

step "Checking your system"
say "System: $OS"
case "$OS" in
  windows)
    warn "On Windows, the PowerShell installer is the better fit:"
    say  "  irm https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.ps1 | iex"
    ;;
  linux | wsl)
    say "Codex can record a Linux X11 desktop with the Clipy CLI. To show Codex a Mac or"
    say "Windows screen, record with the Clipy app there and hand Codex the link or file."
    ;;
esac

command -v node >/dev/null 2>&1 \
  || die "Node.js $MIN_NODE or later is needed. Install it from https://nodejs.org (or: brew install node), then run this again."
NODE_VERSION="$(node --version)"
version_ge "$NODE_VERSION" "$MIN_NODE" \
  || die "Node.js $MIN_NODE or later is needed; you have $NODE_VERSION. Update it from https://nodejs.org, then run this again."
say "Node.js: $NODE_VERSION"
command -v npx >/dev/null 2>&1 || die "npx was not found. It ships with Node.js; reinstall Node.js from https://nodejs.org."

if [ "$MODE" = "setup" ]; then
  command -v codex >/dev/null 2>&1 \
    || die "The Codex CLI was not found on your PATH. Install it first (https://developers.openai.com/codex/cli), or run with --skill-only."
  say "Codex: $(codex --version 2>/dev/null | head -n 1)"

  step "Setting up Clipy for Codex"
  say "This signs you in to Clipy (a browser window opens), installs the Clipy skill"
  say "and registers the Clipy MCP server with Codex. Re-running is safe."
  run_interactive npx -y "$CLI_PACKAGE" setup codex
else
  step "Installing the Clipy skill for Codex"
  run npx -y "$CLI_PACKAGE" agents install codex
fi

step "Done"
if [ "$MODE" = "setup" ]; then
  cat <<EOF
To record your screen you also need the Clipy app on your Mac or Windows PC:
  https://clipy.online/download   (free to start: 7-day trial, no card)
EOF
else
  cat <<EOF
Skill only: Codex can read Clipy links and .arec files, turn YouTube and Loom
videos into context and record locally with --local, all without an account.
For the MCP server and your Clipy library, run this again without --skill-only.
EOF
fi
cat <<EOF

Then start a new Codex session and try:
  ${BOLD}"Record my screen and mic while I show you the bug, then fix it."${RESET}  (Mac, Clipy app open)
  ${BOLD}"Read https://clipy.online/video/<id> and do what I asked in it."${RESET}
  ${BOLD}"Watch https://www.youtube.com/watch?v=<id> and list the setup steps."${RESET}

Something not working? Run: npx -y $CLI_PACKAGE doctor
EOF
