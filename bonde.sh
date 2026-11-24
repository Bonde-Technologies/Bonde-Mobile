#!/usr/bin/env bash
# =============================================================================
# Bonde Mobile — interactive build / run helper (Flutter, flavors dev/prod).
#   Usage:  ./bonde.sh          (run from anywhere in this repo)
# =============================================================================
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Environment tools work without starting the app or installing its runtime.
case "${1:-}" in
  env:init|env:pull|env:push|env:plan|env:validate|env:export|env:github)
    command_name="${1#env:}"; shift
    cd "$PROJECT_DIR" || exit 1
    exec node scripts/env-vercel.mjs "$command_name" "$@"
    ;;
esac


RESET=$'\033[0m'
BOLD=$'\033[1m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
CYAN=$'\033[36m'
RED=$'\033[31m'
DIM=$'\033[2m'

title() { printf '\n%b%b%s%b\n\n' "$BOLD$CYAN" "== " "$1" "$RESET"; }
info()  { printf '%b   %b\n' "$CYAN"   "$1$RESET"; }
ok()    { printf '%b   %b\n' "$GREEN"  "$1$RESET"; }
warn()  { printf '%b   %b\n' "$YELLOW" "$1$RESET"; }
fail()  { printf '%b   %b\n' "$RED"    "$1$RESET"; }
dim()   { printf '%b   %b\n' "$DIM"    "$1$RESET"; }

die()   { fail "$1"; exit 1; }

on_int() { printf '%b\n' "${RESET}${YELLOW}   Interrupted.${RESET}"; exit 130; }
trap on_int INT

require() { command -v "$1" >/dev/null 2>&1 || die "Missing required tool: '$1'"; }

enter() { printf '\n%b' "$DIM   Press Enter to continue$RESET"; read -r _; }

run_cmd() {
  local cmd="$1"
  printf '\n%b   $ %b\n' "$GREEN" "$cmd$RESET"
  eval "$cmd"
  local rc=$?
  if [ "$rc" -eq 0 ]; then
    ok "Finished OK."
  else
    fail "Command exited $rc."
  fi
  return "$rc"
}

# --- pickers -----------------------------------------------------------------
# Sets the caller's variable ($1) to dev|prod. Returns 1 on Back.
pick_flavor() {
  local __var="$1"
  while true; do
    title "Bonde Mobile — flavor"
    printf '  %b  Dev     (com.bonde.dev)\n'  "$BOLD[1]$RESET"
    printf '  %b  Prod    (com.bonde)\n\n'    "$BOLD[2]$RESET"
    printf '  %b  Back\n\n' "$BOLD[b]$RESET"
    printf '%b> %b' "$GREEN" "$RESET"
    read -r choice
    case "$choice" in
      1) printf -v "$__var" "dev";  return 0 ;;
      2) printf -v "$__var" "prod"; return 0 ;;
      b|B) return 1 ;;
      *) warn "Invalid choice: $choice" ;;
    esac
  done
}

# Sets the caller's variable ($1) to debug|release. Returns 1 on Back.
pick_build_type() {
  local __var="$1"
  while true; do
    title "Bonde Mobile — build type"
    printf '  %b  Debug build\n'   "$BOLD[1]$RESET"
    printf '  %b  Release build\n\n' "$BOLD[2]$RESET"
    printf '  %b  Back\n\n' "$BOLD[b]$RESET"
    printf '%b> %b' "$GREEN" "$RESET"
    read -r choice
    case "$choice" in
      1) printf -v "$__var" "debug";  return 0 ;;
      2) printf -v "$__var" "release"; return 0 ;;
      b|B) return 1 ;;
      *) warn "Invalid choice: $choice" ;;
    esac
  done
}

check_devices() {
  if ! flutter devices 2>/dev/null | grep -q '•'; then
    warn "No devices detected — 'flutter run' needs a connected device or emulator."
    printf '%b   Continue anyway? [y/N]: %b' "$YELLOW" "$RESET"
    read -r ans
    case "${ans:-n}" in
      y|Y) return 0 ;;
      *)   return 1 ;;
    esac
  fi
  return 0
}

# --- actions -----------------------------------------------------------------
run_mobile() {
  local flavor="" type=""
  pick_flavor flavor   || return 0
  pick_build_type type || return 0
  check_devices || return 0
  local extra=""
  [ "$type" = "release" ] && extra=" --release"
  run_cmd "flutter run --flavor $flavor$extra"
}

build_apk() {
  local flavor="" type=""
  pick_flavor flavor   || return 0
  pick_build_type type || return 0
  run_cmd "flutter build apk --$type --flavor $flavor"
}

build_appbundle() {
  local flavor=""
  pick_flavor flavor || return 0
  dim "AppBundles are always release builds (for Play Store upload)."
  run_cmd "flutter build appbundle --flavor $flavor"
}

# --- menu --------------------------------------------------------------------
main() {
  require flutter
  cd "$PROJECT_DIR" || die "Cannot enter $PROJECT_DIR"

  while true; do
    title "Bonde Mobile — build / run helper"
    printf '  %b  Run on a device        %b\n' "$BOLD[1]$RESET" "$DIM flutter run --flavor <dev|prod>$RESET"
    printf '  %b  Build APK              %b\n' "$BOLD[2]$RESET" "$DIM flutter build apk [--debug|--release] --flavor ...$RESET"
    printf '  %b  Build AppBundle (prod)  %b\n' "$BOLD[3]$RESET" "$DIM flutter build appbundle --flavor ...$RESET"
    printf '  %b  Environment sync commands: ./bonde.sh env:pull / env:push / env:plan\n' "$BOLD[e]$RESET"
    printf '  %b  Quit\n\n' "$BOLD[q]$RESET"
    printf '%b> %b' "$GREEN" "$RESET"
    read -r choice
    case "$choice" in
      1) run_mobile ;;
      2) build_apk ;;
      3) build_appbundle ;;
      e|E) printf 'Use ./bonde.sh env:pull --environment preview or env:push --environment preview\n' ;;
      q|Q) ok "Bye!"; exit 0 ;;
      *) warn "Invalid choice: $choice" ;;
    esac
    enter
  done
}

main