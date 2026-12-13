#!/bin/sh
# test_doors.sh — every door named in README "Requirements and floor" (mac-claude-migration.sh,
# backup.sh, restore.sh) must probe WORKS or REASON at the base floor — never CRASH, never
# SILENT, never a skip. Run: sh tests/test_doors.sh
# The probe classifier (floor-sandbox.sh, run-to-completion >= 1.13): WORKS = exit 0 + stdout;
# REASON = non-zero + a stderr line naming the dependency or an install command; SILENT/CRASH
# fail here. A missing probe tool is a FAIL, not a skip.
#
# The bare front door is probed as its DESIGNED non-terminal mode (overview + exit 2) by a
# direct assertion below, not through the classifier: that refusal is intentional behaviour
# (no dependency is missing), which the WORKS/REASON/SILENT/CRASH buckets cannot express.
# Usage: test_doors.sh [--help]
set -u
[ "${1:-}" = "--help" ] && { sed -n '1,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }
[ $# -gt 0 ] && { echo "unexpected argument: $1" >&2; exit 2; }
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
fail=0; pass=0
check() { if [ "$1" -eq 0 ]; then pass=$((pass+1)); printf 'ok   %s\n' "$2"; else fail=$((fail+1)); printf 'FAIL %s\n' "$2"; fi; }

FS=${FLOOR_SANDBOX:-$(command -v floor-sandbox.sh || true)}
if [ -z "$FS" ]; then
  echo "FAIL floor-sandbox.sh not found (run-to-completion >= 1.13 bin must be on PATH, or set FLOOR_SANDBOX) — cannot probe the floor"
  exit 1
fi

STEPS=$(mktemp)
printf '# dummy step list — only --probe is used\n' > "$STEPS"
T=$(mktemp -d)
trap 'rm -f "$STEPS"; rm -rf "$T"' EXIT

probe() { # <name> <cmd>
  out=$("$FS" macos "$STEPS" --probe "$2" 2>/dev/null | tail -1)
  case $out in
    WORKS*|REASON*) check 0 "$1: $out" ;;
    *) check 1 "$1: $out" ;;
  esac
}

# --- the doors at the base floor (fresh temp HOME, curated PATH, /bin/bash 3.2, no CLT) ---
probe front-door-help  "\"$ROOT/mac-claude-migration.sh\" --help"
probe front-door-backup-passthrough "\"$ROOT/mac-claude-migration.sh\" backup --help"
probe front-door-restore-passthrough "\"$ROOT/mac-claude-migration.sh\" restore --help"
probe backup-help      "\"$ROOT/backup.sh\" --help"
probe backup-dry-run   "\"$ROOT/backup.sh\" --dry-run"
probe backup-list-destinations "\"$ROOT/backup.sh\" --list-destinations"
probe restore-help     "\"$ROOT/restore.sh\" --help"

# restore.sh's real first screen: argument handling, archive validation, then the brew gate.
# The gate fires BEFORE any write to $HOME (unpack happens in a mktemp dir), so a fake
# archive is a safe probe: no brew at the base floor -> exit 1 + ONE reason naming Homebrew
# and its install command = REASON, the floor contract for the restore feature.
mkdir -p "$T/fakearchive/home"
tar czf "$T/fake.tgz" -C "$T/fakearchive" home
probe restore-no-brew-reason "\"$ROOT/restore.sh\" \"$T/fake.tgz\""

# --- designed non-terminal refusal of the bare front door (direct, not the classifier) ---
out=$("$ROOT/mac-claude-migration.sh" </dev/null 2>"$T/bare.err"); rc=$?
[ "$rc" -eq 2 ] && [ -z "$out" ] && grep -q 'mac-claude-backup' "$T/bare.err"
check $? "front-door bare non-terminal: exit 2 + overview on stderr (documented refusal)"

echo "== kit vendored (rtc-ship's door-kit check runs the sha256 gate at ship time) =="
[ -f "$ROOT/lib/door/door-kit.json" ] && [ -f "$ROOT/lib/door/door.sh" ]
check $? "lib/door/door-kit.json + door.sh present"

if [ "$fail" -eq 0 ]; then
  printf 'all doors WORKS/REASON at the base floor\n'
fi
printf '%d passed, %d failed\n' "$pass" "$fail"
exit "$fail"
