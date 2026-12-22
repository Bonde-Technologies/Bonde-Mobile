#!/usr/bin/env bash
# Bonde Mobile — Android/iOS builds and runs with the same public backend config.
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

case "${1:-}" in
  env:init|env:pull|env:push|env:plan|env:validate|env:export|env:github)
    command_name="${1#env:}"; shift
    exec node scripts/env-vercel.mjs "$command_name" "$@"
    ;;
esac

usage() {
  cat <<'HELP'
Usage: ./bonde.sh                         Interactive build menu
       ./bonde.sh <command> [dev|prod] [options]

Commands:
  run                    Run on a connected Android/iOS device
  build:apk              Android APK
  build:appbundle        Android Play Store bundle (release)
  build:ios              iOS device app (macOS + Xcode)
  build:ipa              Signed IPA for TestFlight/App Store (macOS + Xcode)
  build:ios-simulator    iOS simulator app (macOS + Xcode, debug)
  icons                  Regenerate Android/iOS icons from the supplied artwork

Options: --debug, --release, --dry-run; other Flutter options are forwarded.
Default flavor: prod. Default build: release (run/simulator default to debug).
API_URL defaults to https://api.usebonde.com/api on BOTH platforms/flavors.
Override API_URL for a different backend; prod requires HTTPS and a /api suffix.
Optional public SOCKET_URL and SUPABASE_URL are passed to Flutter when set.
Examples:
  ./bonde.sh build:ipa prod
  ./bonde.sh build:ios dev --debug --no-codesign
  ./bonde.sh build:ios-simulator dev
  ./bonde.sh build:apk prod --dry-run
  API_URL=http://192.168.1.10:3001/api ./bonde.sh run dev -d <device-id>
HELP
}

die() { printf '%s\n' "$*" >&2; exit 1; }
require() { command -v "$1" >/dev/null 2>&1 || die "Missing required tool: $1"; }

execute() {
  local action="$1"; shift
  local flavor=prod mode=release dry_run=false
  local -a extra=() cmd=()
  case "$action" in run|build:ios-simulator) mode=debug ;; esac
  if [[ "${1:-}" == dev || "${1:-}" == prod ]]; then flavor="$1"; shift; fi
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run) dry_run=true ;;
      --debug) mode=debug ;;
      --release) mode=release ;;
      *) extra+=("$1") ;;
    esac
    shift
  done
  case "$action" in
    run) cmd=(run) ;;
    build:apk) cmd=(build apk) ;;
    build:appbundle) [[ "$mode" == release ]] || die 'App bundles require --release.'; cmd=(build appbundle) ;;
    build:ios) cmd=(build ios) ;;
    build:ipa) [[ "$mode" == release ]] || die 'IPA builds require --release.'; cmd=(build ipa) ;;
    build:ios-simulator) [[ "$mode" == debug ]] || die 'Simulator builds require --debug.'; cmd=(build ios --simulator) ;;
    *) die "Unknown command: $action (see ./bonde.sh --help)" ;;
  esac
  local api_url="${API_URL:-https://api.usebonde.com/api}"
  api_url="${api_url%/}"
  [[ "$api_url" =~ ^https?://[^[:space:]]+/api$ ]] || die 'API_URL must be an HTTP(S) URL ending in /api.'
  [[ "$flavor" != prod || "$api_url" == https://* ]] || die 'Production builds require an HTTPS API_URL.'
  cmd+=("--$mode" --flavor "$flavor" "--dart-define=API_URL=$api_url" "--dart-define=APP_ENV=$flavor")
  [[ -z "${SOCKET_URL:-}" ]] || cmd+=("--dart-define=SOCKET_URL=$SOCKET_URL")
  [[ -z "${SUPABASE_URL:-}" ]] || cmd+=("--dart-define=SUPABASE_URL=$SUPABASE_URL")
  cmd+=("${extra[@]}")
  printf 'Backend: %s\nCommand: ' "$api_url"
  printf '%q ' env "API_URL=$api_url" flutter "${cmd[@]}"
  printf '\n'
  if [[ "$dry_run" == true ]]; then return 0; fi
  case "$action" in
    build:ios|build:ipa|build:ios-simulator)
      [[ "$(uname -s)" == Darwin ]] || die 'iOS builds require macOS with Xcode. Run this same command on a Mac; use --dry-run to inspect it here.'
      require xcodebuild
      xcodebuild -version >/dev/null || die 'Xcode command-line tools are not ready. Run flutter doctor -v.'
      ;;
  esac
  require flutter
  # main.dart loads this bundled asset even when Dart defines are supplied.
  # A fresh checkout must have it; only public mobile configuration belongs here.
  if [[ ! -f .env ]]; then
    printf 'API_URL=%s\nAPP_ENV=%s\nSOCKET_URL=%s\nSUPABASE_URL=%s\n' \
      "$api_url" "$flavor" "${SOCKET_URL:-}" "${SUPABASE_URL:-}" > .env
  fi
  # Android reads API_URL from the process environment; iOS reads dart defines.
  # Supplying the same value through both paths prevents platform drift.
  API_URL="$api_url" flutter "${cmd[@]}"
}

icons() {
  require dart
  dart run flutter_launcher_icons
}

menu() {
  local choice flavor mode action
  while true; do
    printf '\nBonde Mobile — build / run\n'
    printf '  1) Run on a device\n  2) Build Android APK\n  3) Build Android AppBundle\n'
    printf '  4) Build iOS device app\n  5) Build iOS IPA (TestFlight / App Store)\n  6) Build iOS simulator app\n'
    printf '  7) Regenerate app icons\n  e) Environment commands\n  q) Quit\n> '
    read -r choice || return 0
    case "$choice" in
      1) action=run ;;
      2) action=build:apk ;;
      3) action=build:appbundle ;;
      4) action=build:ios ;;
      5) action=build:ipa ;;
      6) action=build:ios-simulator ;;
      7) icons || printf 'Icon generation failed.\n' >&2; continue ;;
      e|E) printf 'Use ./bonde.sh env:export or env:github; see ./bonde.sh --help for builds.\n'; continue ;;
      q|Q) return 0 ;;
      *) printf 'Invalid choice.\n'; continue ;;
    esac
    printf 'Flavor [dev/prod] (default prod): '
    read -r flavor || return 0
    flavor="${flavor:-prod}"
    [[ "$flavor" == dev || "$flavor" == prod ]] || { printf 'Invalid flavor.\n'; continue; }
    mode=release
    case "$action" in
      run|build:apk|build:ios)
        printf 'Build type [debug/release] (default debug): '
        read -r mode || return 0
        mode="${mode:-debug}"
        [[ "$mode" == debug || "$mode" == release ]] || { printf 'Invalid build type.\n'; continue; }
        ;;
      build:ios-simulator) mode=debug ;;
    esac
    # Isolate failures so the interactive menu remains available.
    (execute "$action" "$flavor" "--$mode") || printf 'Build/run failed; review the error above.\n' >&2
  done
}

case "${1:-}" in
  '') menu ;;
  -h|--help|help) usage ;;
  icons) icons ;;
  *) execute "$@" ;;
esac
