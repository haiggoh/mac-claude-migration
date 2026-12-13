# 📦 mac-claude-migration

Move a whole Claude Code setup to a new Mac: **package what cannot be
redownloaded, reinstall everything that can.**

## Install

```sh
brew trust --formula haiggoh/tap/mac-claude-migration   # once: Homebrew 7+ refuses untrusted taps
brew install haiggoh/tap/mac-claude-migration
# puts mac-claude-migration (front-door menu), mac-claude-backup and
# mac-claude-restore on your PATH; the tap's hourly auto-bump keeps the
# formula on the newest release, so `brew update && brew upgrade
# mac-claude-migration` is all the updating you do (`brew upgrade` alone
# only refreshes the tap when the last update is over 24 h old)
```

`mac-claude-migration` with no arguments opens a small menu (1 backup,
2 restore, q quit) on a terminal; `--help` prints an overview naming the
two commands. `mac-claude-migration backup|restore ...` passes straight
through.

No Homebrew (or prefer the scripts)? Clone this repo and run them directly:

```console
$ ./backup.sh --dry-run          # show what would be captured, write nothing
$ ./backup.sh                    # interactive: destination menu (see below)
                                  # piped/scripted: -> ~/claude-migration/claude-migration-<stamp>.tar.gz
$ ./backup.sh /some/dir          # writes into /some/dir, menu stays shut
$ ./backup.sh --list-destinations   # machine-readable candidate list, exit 0
$ ./restore.sh <archive.tar.gz>  # on the new Mac
$ ./tests/run-all.sh
ALL SUITES PASSED
```

## Choosing destinations (interactive menu)

On a terminal, a bare `backup.sh` opens a destination selector (modelled on the
iphone-backup tool): it detects the common cloud-provider roots
(`~/Library/CloudStorage/*`, plus legacy `~/Dropbox`/`~/OneDrive` and iCloud Drive),
shows the default output directory first with its path, and lets you pick **several
destinations at once** (`1 3` or `1,3`; `a` = all detected *cloud* directories;
`Enter` = default only) or a custom directory (`c`, with a confirm before any
`mkdir`). The archive is built in the primary (first picked) destination and copied —
sha256-verified, byte-accurate — to each additional one; a failed copy warns and never
fails the backup. If the pick contains **only cloud directories**, the archive is built
once in a temp dir, copied to each cloud dir, and the temp dir is auto-removed after
the first verified copy — the local default is kept only when you explicitly pick it.
No prompt after the destination is chosen offers an abort. Piped, scripted, cron and
explicit-directory runs never open the menu and behave exactly as before.

## What it captures, and what it deliberately does not

**Packaged** — local-only state with no other source: session transcripts, memory,
settings and hooks, the `.claude.json` project map, the plugin *selection*
manifest, dotfiles, and secrets.

**Reinstalled, not copied** — anything public: Homebrew formulae, git repos
(recorded as remote + exact SHA, plus an overlay of your uncommitted work),
virtualenvs, `node_modules`, pipx tools, plugin *payloads*, the Claude binary.
Recording a version is smaller and more honest than shipping a stale copy.

## ⚠️ The archive contains secrets

SSH keys, API keys, a `gh` token. It is written `chmod 600`. Transfer it by
AirDrop, USB, or another encrypted channel — never email or a cloud paste. This
repo's `.gitignore` refuses `*.tar.gz` so an archive cannot be committed by
accident: the scripts belong in git, the payload never does.

## Tests, and why they exist

`tests/run-all.sh` covers two things that actually broke:

**CLI contract.** Both scripts once mishandled `--help`. `backup.sh --help`
*ignored the flag and started the backup*; `restore.sh --help` read `--help` as
an archive filename, printed `archive not found: --help`, and exited **0** — a
failed probe that looked successful. Now arguments are parsed before any work, an
unknown flag exits non-zero from the parser, and the tests assert the script's own
diagnostic rather than accepting an incidental downstream failure.

**Capture shapes.** `~/.api_keys` changed from a single sourceable file into a
directory of one-secret-per-file. The rsync leg kept working (`rsync -a` is
recursive) but a `cp` without `-r` would have silently dropped it, and the
scripts' own documentation went stale — including a restore verification step that
would now always fail and make a good restore look broken. These tests replay the
real copy against a fake `$HOME`, assert `700`/`600` modes survive both legs, and
fail if the docs drift back.

Both suites were **mutation-tested**: run against the pre-fix scripts they report
9 failures. A suite that cannot fail proves nothing, so that check is the point.

## Configure what gets captured (per machine)

Extra files are **not** hardcoded:

```sh
export MIGRATION_EXTRA_FILES="projects/notes.md"          # extra files to capture
```

or put one path per line in `~/.claude-migration-extra-files` (`#` comments ok).

**Git repos are discovered automatically (0.2.0).** With `MIGRATION_REPOS` unset,
`backup.sh` scans `$HOME` (pruned — never enters `~/Library`, cloud-sync dirs,
caches, `node_modules`/`.venv`, the output dir, or anything the archive already
captures), finds every repo (including linked worktrees), and merges them into
`~/.claude-migration-repos`. On a terminal it asks only what it cannot decide
alone — the mode (review vs automatic), and ONE batch question for all no-remote
repos (`a` copy all / `n` leave all out / `o` decide one by one, or type repo
numbers such as `2,7` to copy just those) — and remembers each answer.
On scripts/pipes it never prompts: no-remote repos are parked as `?` lines and
join the batch menu on the next terminal run.

**Build output is never archived (0.3.1).** `node_modules`, `.venv`/`venv`,
`__pycache__`, any directory holding a `CACHEDIR.TAG`, and cargo `target/` dirs
(recognised by `.rustc_info.json` or a `<profile>/.fingerprint`, so a plain folder
that is merely *named* `target` is kept) are skipped in every copy leg — they are
rebuilt on the new Mac. On a terminal run `~/.claude/backups` (session safety
snapshots) is offered with its size: include it (Enter) or leave it out.

**Progress (0.3.1).** On a terminal every long step draws one live status line
(spinner + elapsed time; a bar and percentage for packing and for each cloud copy),
so a big backup never looks wedged. Piped and scripted runs stay plain;
`MCM_PROGRESS=1` forces the line on, `0` forces it off. Interrupting a run (Ctrl-C,
closing the window) removes its partial staging copy and unfinished archive —
including the temp build dir of a cloud-only pick, which holds your secrets.

The list file stays hand-editable, one path per line (`#` comments ok):

- `path` — record: remote + exact commit + uncommitted overlay on restore
- `!path` — excluded, never offered again
- `+path` — copy the whole tree (incl. `.git`) into the archive (`repo-copies/`)
- `?path` — undecided (found without a remote on a non-terminal run)

To forget all remembered answers and be asked again: `bash backup.sh
--reset-choices`, or choose it in the startup menu on a terminal run.
`MIGRATION_REPOS="a:b"` (colon-separated, relative to `$HOME`) still overrides
everything — no discovery, no prompts, no file writes.

The source user/home are stored in the archive's `meta.env`, and `restore.sh`
rewrites absolute-path symlinks that pointed into the source home to the new
`$HOME` — so the username may differ between the machines.

## Requirements and floor

| feature | needs | on the floor (macOS, no CLT, bash 3.2, no Homebrew) | root-free route |
|---|---|---|---|
| `mac-claude-migration.sh` (front door, menu + pass-through) | bash ≥ 3.2 | WORKS (`sh tests/test_doors.sh` probes it) | — |
| `backup.sh` (archive build, `--dry-run`, `--list-destinations`) | bash ≥ 3.2, rsync, git, tar (all base macOS) | WORKS | — |
| `backup.sh` Homebrew recording (step 5) | `brew` if present | skipped silently when absent (public toolchain — recording it is optional) | Homebrew install script |
| `restore.sh` (archive restore) | bash ≥ 3.2, rsync, git, tar; `brew` for the toolchain leg | gate prints ONE reason naming Homebrew + its install command, exit 1, before touching `$HOME` | Homebrew install script (printed verbatim) |
| `restore.sh` venv/node/pipx legs | `uv` / `npm` / `pipx` if present | guarded with `command -v`; absent → warn + route, never crash | brew / pipx (recorded in the archive) |

No door needs Python, Node, or any Homebrew-only tool; the only `brew`/`uv`/`npm`
uses are guarded optional legs that name their install route when missing.

Full compatibility at the floor: **yes** — every door probes WORKS or REASON at
the base floor (`sh tests/test_doors.sh`, floor declared in `rtc-ship.json`).

The scripts use `$HOME` throughout and carry no machine-specific paths; the
username may differ between source and target Macs (see above). The vendored
`lib/door/` kit (`door-kit.json`, sha256-pinned) is the floor contract's anchor;
run-to-completion's ship gate checks it against its source.

## License

MIT
