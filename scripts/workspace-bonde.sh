#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
command_name="${1:-}"
project="${2:-all}"
# Mobile build commands can also be launched from the workspace root.
case "$command_name" in
  '')
    exec bash "$ROOT/Bonde-Mobile/bonde.sh"
    ;;
  run|build:apk|build:appbundle|build:ios|build:ipa|build:ios-simulator|icons)
    shift
    if [[ "${1:-}" == mobile ]]; then shift; fi
    exec "$ROOT/Bonde-Mobile/bonde.sh" "$command_name" "$@"
    ;;
esac
if [[ "$command_name" != env:* ]]; then
  printf 'Mobile builds: ./bonde.sh build:ipa mobile prod (or build:ios / build:ios-simulator / build:apk)\n'
  printf 'Usage: ./bonde.sh env:<init|pull|push|plan|validate|export|github> <all|backend|admin|web|mobile> [options]\n'
  exit 1
fi
shift
if [[ $# -gt 0 && "$1" != --* ]]; then shift; else project=all; fi
case "$project" in
  backend) projects=(Bonde-Backend) ;;
  admin) projects=(Bonde-Admin) ;;
  web) projects=(Bonde-Web) ;;
  mobile) projects=(Bonde-Mobile) ;;
  all) projects=(Bonde-Backend Bonde-Admin Bonde-Web Bonde-Mobile) ;;
  *) printf 'Unknown project: %s\n' "$project"; exit 1 ;;
esac
for folder in "${projects[@]}"; do
  if [[ "$folder" == Bonde-Mobile && ( "$command_name" == env:pull || "$command_name" == env:push ) ]]; then
    printf 'Bonde-Mobile: no Vercel host; use env:export or env:github for build configuration.\n'
    continue
  fi
  printf '%s: %s\n' "$folder" "$command_name"
  (cd "$ROOT/$folder" && ./bonde.sh "$command_name" "$@")
done
