# Changelog

Each release names what changed and what an installed copy has to merge. Installed skills are copies:
run `tools/hm-lock.sh status --from <new download>` from your project to see which installed items are
behind, then merge each one (keep your filled values, `.env` files and generated tables; take the
product's changes) and record it again with `tools/hm-lock.sh record`. `getting-started.claude.md`
("An installed skill is a copy") has the full procedure.

## Unreleased

**Claude Code users: your installed `/ship` may not be running.** Current Claude Code has a built-in skill named
`ship` (registered as `ship-local`). While it is on, a project skill named `ship` is not loaded: startup prints
`Not loaded: your /ship`, and a typed `/ship` runs the built-in instead of the installed pipeline. The onboarding
never runs `ship` during the install, so it did not notice. Onboarding step 6 now adds the override below when it
installs `ship`.

To merge: add `"skillOverrides": { "ship-local": "off" }` to `.claude/settings.json` (or
`.claude/settings.local.json`, whichever your hooks wiring uses), merged into the existing object, then restart
Claude Code. Key it on `ship-local`, never `ship`: `"ship": "off"` also switches off the installed skill. The
built-in `/steward` stays on. With the hooks on, the protected-file guard asks before this edit; that is expected.

How Claude Code versions behave with a project skill named `ship`:

- The first builds with the built-in: a typed `/ship` still ran the project skill, but the skill list the model
  sees showed only the built-in, so agents and skill hand-offs could run the wrong one. The override fixes the list.
- 2.1.331 to 2.1.332: the project skill is not loaded whatever `skillOverrides` says. Only
  `CLAUDE_CODE_DISABLE_SHIP=1` works, and it also turns off `/steward`.
- 2.1.337: the override alone works, and the startup notice recommends it.

Still `Not loaded` with the override set: update Claude Code. Stopgap: `"env": { "CLAUDE_CODE_DISABLE_SHIP": "1" }`
in a settings file (2.1.331 or later; also turns off `/steward`). Last resort: rename the skill (this breaks every
doc and cross-skill reference to `ship`).

## 0.1.1

**Windows users: update now.** On Windows, 0.1.0's `tools/hm-feedback.sh` privacy check did not run (Git for
Windows' `grep` aborts on `-iF`, which read as "no match"), so a feedback message could carry your home folder's
path. It now folds case itself, also matches the `C:\…`, `C:/…` and `/c/…` spellings of a path, and refuses to send
when a check cannot run. To merge: take `tools/hm-feedback.sh`.

Also fixed since 0.1.0 (to merge: take `skills/ship/bin/`, `skills/worktree/bin/worktree-lib.sh` and
`hooks/review-nudge.sh`):

- `ship`: a closing keyword is recognised in every spelling GitHub resolves (`#N`, `GH-N`, `owner/repo#N`, the
  issue URL); a value flag given last (`--pr`, `--file`, `--note`, …) exits 2 instead of looping forever;
  `--admin=…` is refused like `--admin`; `TEST_GLOBS` match a top-level test file with `**/`.
- `worktree`: the in-use check finds its own process under macOS's bash 3.2.
- `review-nudge`: Windows paths (`C:\…`) in the transcript are matched to the repository.
- Onboarding: numbering in a message that waits for you starts at 1 (decisions, then questions); Claude Code's own
  "commit only when asked" instruction is not an instruction file, and approving the plan is the ask; a 403 on a
  private repository's branch protection reads "not available on this plan".

Fixes a first install on Windows that could lock every session out. To merge: take `hooks/` (all of it: the guard,
the commit check, `hook-lib.sh` and `hooks-check.sh` changed together) and the onboarding's two `.gitattributes`
lines; if your copy was checked out with CRLF, first run, in your own terminal at the repository's top,
`git ls-files .claude | git -c core.autocrlf=false checkout-index -f --stdin`.

- Onboarding Step 0 appends `*.sh text eol=lf` and `.claude/** text eol=lf` to your `.gitattributes` (append only,
  shown in the plan, in Step 0's commit). Git for Windows' default `core.autocrlf=true` otherwise checked the pack
  out with CRLF, and a CRLF hook script exits with an error that blocks every tool call, in warn mode too. A rule
  of yours that conflicts, or a file already committed with CRLF, is a Phase 1 question, never an overwrite.
- The protected-file guard no longer refuses every call when it cannot read its own configuration (a malformed
  `hooks.env`, an unreadable protected list) or has no JSON parser. It refuses (or asks about) only calls that touch,
  or may touch, a protected path (the settings files, anything under `.claude/`, every glob it can still read) and
  allows the rest with a warning that names the problem and its one-line repair. Without a parser it judges the
  call's `tool_input` text, never the transcript path.
- The commit check: a malformed `hooks.env` refuses only commits, with the repair command; without a parser only a
  command that says `git … commit` is judged, from its `tool_input` text.
- `hooks-check.sh` reports CRLF files under `.claude/hooks` and `.claude/skills`, and a missing jq or a `python3` that
  does not run (the Microsoft Store stub), each as a WARN with its fix. It still reports a fully CRLF hooks folder
  (itself included) instead of failing on its own first line.
- The onboarding's Windows prerequisites: after `winget install jqlang.jq GitHub.cli`, open a new terminal and confirm
  `jq --version` (or add WinGet's Links folder to PATH), and start Claude Code from that terminal.
- New skill `tutorial`: a short, read-only walkthrough of what the repository has installed, for the session after
  the onboarding. It names the main flow (`/start <issue>` → `/review-plan` → build → `/review-code` → `/ship` →
  `/retro`) and the side tools (`/checkpoint`, `/trim`, `/peer-review`, `/worktree`) with when to use each, only for
  the skills actually installed (and how to add a missing one); says which hooks are in warn mode and which enforce
  (through the installed `hooks-check.sh`) and ship's `REVIEW_GATE`; lists the open onboarding follow-ups from
  `<docs root>/humanmaxxing-follow-ups.md` with the next one to do; and ends with one concrete next step. A missing
  file is one line, never a stop. Its only grants are its data script (`bin/tutorial-data.sh`), `Read`, `Glob` and
  `Grep`. The onboarding installs it at step 7 with `peer-review` and `trim`, always (a same-name skill of yours is
  kept), and its final message now ends: restart the session, then run `/tutorial`. **To merge:** copy
  `skills/tutorial/` into `.claude/skills/tutorial/` and record it with `tools/hm-lock.sh record`; nothing to fill.
- Onboarding step 11 pins the follow-ups file's format (one `## <title>` section per item, in the order to do them; a
  finished item is deleted), which `/tutorial` reads.

## 0.1.0

First public release. Everything is new; there is nothing to merge.

- New skill `trim`: writes a `/compact` command tailored to the conversation, for you to paste. Before a compact
  headed for a ship or a commit of unreviewed code, it checks ship's review sentinel
  (`ship-sentinel.sh --contract=2 verify review`) and runs review-code first; without ship it skips the check and
  says so. The onboarding installs it at step 7, with no question. Its file goes to a folder in your home
  directory (`COMPACT_DIR`, worked default `$HOME/.cache/trim`), never a shared temp folder: it holds a summary of
  the conversation.
- `skills/peer-review` (new): a three-axis verdict (Code, Test coverage, Merge-readiness) on someone else's pull
  request, from targeted reads of the diff and the code at the PR's head commit, with `file:line` evidence. Its
  grants are `gh` and `git` reads only (the one `git fetch` per PR asks); it comments, approves or merges only when
  you ask. The onboarding installs it at step 7, with no question, filling its Configuration block from answers
  it already has. `review-code` stays the review for your own changes.

- Onboarding step 8 wires the protected-file guard and the commit check in warn mode (`hooks-install.sh --mode warn`:
  they print what they would have asked about or refused and never block); switching them on (`--mode enforce`) is
  the last proposed follow-up. A GitHub copy of the repository is recorded as `GH_REPO=owner/repo` in `ship.env`,
  `retro.env` and `worktree.env`, which the `ship`, `retro` and `worktree` scripts honour, and step 12's merge can take
  a mirror route (push to the GitHub copy, open the pull request there). The templates and skills default to no
  particular language stack. `LICENSE` (MIT) and `CONTRIBUTING.md` are new.
- Windows (Claude Code runs commands in Git for Windows' bash): a `.gitattributes` checks every text file out with LF
  line ends, whatever `core.autocrlf` says. Every configuration file and list a script reads (`ship.env`,
  `worktree.env`, `retro.env`, `hooks.env`, the protected-files and critical-paths lists, `.claude/humanmaxxing.lock`)
  reads a CRLF line end as a line end, so a copy checked out with CRLF in your own repository works; a carriage return
  anywhere else in a line is still malformed. The hooks treat a `python3` that does not run (the Microsoft Store
  alias) as no parser, never as unreadable input, and read a native `jq.exe`'s CRLF output; the worktree scripts print
  and compare worktree paths in the shell's own form, not git's `C:/…`. CI runs the suite on Windows too.

- Onboarding: step 8 verifies the hooks offline (`hooks-check.sh` now also runs the wired guard handler),
  with the live check a follow-up after the merge, so no step needs a new session; the install's own commits and
  push run with the repository's git hooks off, and Step 0's dependency install can be skipped and runs with hooks
  managers off; skipping the merge decision merges (through a pull request where the branch is protected); "a copy
  of a GitHub repository" is defined and needs the user's own GitHub evidence; drafts and agent allowlists are
  checked against the repository's docs first; audit install-fixes default to "fix now"; about a third fewer
  decisions, every one with a default; concrete follow-ups (critical paths by fix density, reviewers per busy
  area, rules mined from CI and docs, more guards, no AI attribution).
- `skills/worktree`: `worktree-create.sh --no-install` and `--no-hook-setup`; a clear line when no install runs.
- `hooks/`: the installer warns when `.claude/settings.json` is git-ignored and names the un-ignore lines.
- `skills/review-code`, `skills/review-plan`: `MAX_REVIEWERS`, a hard total of reviewer agents per review
  (`bin/reviewer-fold.sh`), with lenses scored by weighted complexity (`bin/lens-score.sh`, `LENS_WEIGHTS`,
  `SMALL_DIFF_SCORE`, `REVIEWER_STEP_SCORE`, `LENS_MIN_SCORE`, `LENS_CHECK_<agent>`) and hybrid agents that load each
  folded agent's full profile. The onboarding asks the cap last.
- `skills/checkpoint`: `COMMIT` and `AUTOSTASH` modes; the repository's own secret scan is preferred.
- `skills/bootstrap-agents`: `ToolSearch` for builders that review; no catch-all code-reviewer row; the test row
  covers every critical path; a `## Lens` index in every agent; `vendor/` and `third_party/` left out of counts.

- `skills/retro`: a weekly, read-only retrospective (`/retro`), with `bin/retro-data.sh` gathering the numbers and
  `retro.env` as its configuration. The onboarding installs it as step 9 and its first-week calendar runs it weekly.
- Onboarding: the first install never blocks itself. Checks, critical-path end-to-end gates, the second opinion and
  extra guards are tried once and proposed as follow-ups, never switched on during the install. New close-out steps:
  a read-only final audit by a fresh agent (step 10), the follow-ups, filed only with approval or written to a docs
  file (step 11), and a merge decision (step 12), then `maxx-start`. The progress ledger now lives in the report
  folder inside the git directory and is never committed.
- `skills/checkpoint`: a `PUSH` slot (`ask`, the default, `always` or `never`) decides whether a checkpoint pushes;
  a one-line secret-scan default that needs no script in the repository.
- `skills/review-code`, `skills/review-plan`: `TRACKER=none`; a call contract for `SECOND_OPINION_CMD`; a reviewer
  agent without a Write tool returns its findings in its reply (`references/reviewer-prompt.md`).
- `skills/start`: takes a task described in words when the repository has no tracker.
- `templates/CLAUDE.template.md`: never bypass required checks or branch protection unless the user says so for that
  instance; a protected-file guard asks for approval instead of hard-blocking.
- `hooks/`: the first hooks pack (Claude Code). `protected-file-guard.sh` asks for your approval
  before the agent changes a file in `.claude/protected-files.txt`, the hooks folder, or a
  `.claude/settings.json` / `.claude/settings.local.json` that could switch the hooks off (it refuses only in the
  bypass-permissions and don't-ask modes, where nobody can be asked); `commit-check.sh` refuses
  a commit while `COMMIT_CHECK_CMD` fails (and can run from a git `pre-commit` hook too);
  `pending-question-reprint.sh` shows the question the agent is waiting on again at the end of a
  turn. `bin/hooks-install.sh` installs them (plan, then apply only the approved plan);
  `hooks-check.sh` is the session-start check. Onboarding step 8 wires all three, the guard and the commit check
  in warn mode (see the first bullet); question (j) asks where the wiring lives.
- One protected list: `.claude/protected-files.txt`, read by the guard, `ship` and `review-code`. With
  `PROTECTED_FILES` set to `see .claude/protected-files.txt`, the `ship` and `review-code` gates check the
  list plus the guard's always-protected files, and stop when the list file is missing; they are the
  pre-merge check for what the guard's shell check cannot see.

### Known issues

- Windows: the hooks add about 1–2 s to each tool call; `worktree remove` cannot detect programs running in the
  folder there, so it asks before removing.
- `ship`'s CI failure labels and its WIP-commit squash are still prose instructions, not scripted.
- `checkpoint` does not write pass sentinels, so `ship` re-runs the local checks once per pull request.
