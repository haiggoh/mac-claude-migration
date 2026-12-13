#!/bin/bash
# Run every test in this repo. Usage: run-all.sh [--help]
set -u
HERE=$(cd -- "$(dirname -- "$0")" && pwd)
[ "${1:-}" = "--help" ] && { sed -n '2,2p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }
[ $# -gt 0 ] && { echo "unexpected argument: $1" >&2; exit 2; }
RC=0
echo "== CLI contract (args parsed before work) =="; "$HERE/test_cli_contract.sh"   || RC=1
echo; echo "== capture shapes (file vs directory) ==";  "$HERE/test_capture_shapes.sh" || RC=1
echo; echo "== portability (public-release contract) ==";  "$HERE/test_portability.sh"   || RC=1
echo; echo "== branding (📦 banner + h1) ==";            "$HERE/test_branding.sh"      || RC=1
echo; echo "== version consistency (VERSION == CHANGELOG top) =="; "$HERE/test_version_consistency.sh" || RC=1
echo; echo "== destinations (detection + --list-destinations) =="; "$HERE/test_destinations.sh" || RC=1
echo; echo "== discovery (repo auto-discovery walk) ==";    "$HERE/test_discovery.sh"    || RC=1
echo; echo "== repo list (list-file I/O + merge) ==";       "$HERE/test_repo_list.sh"    || RC=1
echo; echo "== flow (discovery wired into the run) ==";      "$HERE/test_flow.sh"         || RC=1
echo; echo "== race tolerance (files vanishing mid-run) =="; "$HERE/test_race.sh"         || RC=1
echo; echo "== prompts (menus, prefs, --reset-choices) ==";  "$HERE/test_prompts.sh"      || RC=1
echo; echo "== repo copies (whole-tree + restore) ==";       "$HERE/test_repo_copies.sh"  || RC=1
echo; echo "== e2e (five-part fake HOME, backup + restore) =="; "$HERE/test_e2e.sh"        || RC=1
echo; echo "== e2e run-2 pty flake regression ==";               "$HERE/test_e2e_run2_pty.sh" || RC=1
echo; echo "== hotfix 0.3.1 (progress, build output, interrupt, menus, lint) =="; "$HERE/test_hotfix_031.sh" || RC=1
echo; echo "== entrypoint wrapper (mac-claude-migration.sh) ==";  "$HERE/test_entrypoint.sh" || RC=1
echo; echo "== doors (base-floor probe: WORKS/REASON, never skip) ==";  "$HERE/test_doors.sh" || RC=1
echo; [ $RC -eq 0 ] && echo "ALL SUITES PASSED" || echo "SOME SUITES FAILED"
exit $RC
