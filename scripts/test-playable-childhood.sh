#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
mode="${1:-narrative-family}"
case "$mode" in
    narrative-family) years="${ERA_YEARS:-8}" ;;
    restore) years="${ERA_YEARS:-0}" ;;
    *) echo "Usage: $0 [narrative-family|restore] [isolated-profile]" >&2; exit 2 ;;
esac
if [[ "$mode" == restore && -z "${2:-}" ]]; then
    echo "Restore requires the profile printed by an earlier run." >&2
    exit 2
fi
if [[ ! "$years" =~ ^([0-9]|[12][0-9]|30)$ ]]; then
    echo "ERA_YEARS must be 0 to 30." >&2
    exit 2
fi
profile="${2:-$(mktemp -d /tmp/eralife-childhood-XXXXXX)}"
if [[ "$mode" == narrative-family && -d "$profile/data" ]]; then
    echo "New life checks require a fresh profile." >&2
    exit 2
fi
mkdir -p "$profile"
profile="$(cd -- "$profile" && pwd)"
mkdir -p "$profile/data" "$profile/config" "$profile/cache" "$profile/screens"
binary="${GODOT_BIN:-$repo_root/build/tools/godot-4.4.1/Godot_v4.4.1-stable_linux.x86_64}"
if [[ "$("$binary" --version)" != 4.4.1.stable.* ]]; then
    echo "Godot 4.4.1 stable is required." >&2
    exit 1
fi
export XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
export ERA_MODE="$mode" ERA_YEARS="$years" ERA_PREVIEW_DIR="$profile/screens"
log="$profile/childhood-$mode.log"
echo "Childhood profile: $profile"
timeout -k 5s 900s "$binary" --path "$repo_root/project" --rendering-method gl_compatibility \
    --script "$repo_root/tests/smoke_playable_childhood.gd" > "$log" 2>&1
rg '^PLAYABLE CHILDHOOD:|^DESKTOP (YEAR|RESTORED|MODES):' "$log"
rg -q '^PLAYABLE CHILDHOOD: .* PASS$' "$log"
rg -q "^DESKTOP MODES: $mode PASS$" "$log"
if rg -q '^SCRIPT ERROR:|Parse Error:|Failed to load script' "$log" || \
    rg '^ERROR:' "$log" | rg -v '^ERROR: [0-9]+ resources still in use at exit'; then
    echo "Godot reported an error. Inspect $log" >&2
    exit 1
fi
