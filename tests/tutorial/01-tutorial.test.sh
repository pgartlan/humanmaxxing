#!/usr/bin/env bash
# The tutorial skill: read-only by its grants (pinned exactly), and its data script never fails the walkthrough when a
# part is missing (no follow-ups file, no hooks.env, no ship.env, nothing installed). Run on throwaway fixtures; the
# fixture's files are compared before and after, so a write by the script fails here.
. "$(dirname "$0")/../lib.sh"
cd "$T_ROOT" || exit 2
TS=skills/tutorial/SKILL.md
TD="$T_ROOT/skills/tutorial/bin/tutorial-data.sh"
check "tutorial: SKILL.md and its data script exist" sh -c 'test -f "$1" && test -f "$2"' _ "$TS" "$TD"

# --- read-only by its grants -----------------------------------------------------------------------------------------
check "tutorial: frontmatter names the skill and closes on line 6" sh -c 'sed -n 1p "$1" | grep -qx -- "---" && sed -n 2p "$1" | grep -qx "name: tutorial" && sed -n 3p "$1" | grep -q "^description: ." && sed -n 4p "$1" | grep -qx "user-invocable: true" && sed -n 6p "$1" | grep -qx -- "---"' _ "$TS"
# Pinned exactly: any added grant fails here and has to be justified. No Write, Edit, NotebookEdit, git, gh, Skill or
# Agent: the walkthrough changes nothing and runs nothing but its own read-only script.
check "tutorial: allowed-tools is exactly the read-only list" sh -c 'sed -n 5p "$1" | grep -qx "allowed-tools: Bash(bash .claude/skills/tutorial/bin/tutorial-data.sh \*), Read, Glob, Grep"' _ "$TS"
check "tutorial: no write or mutating grant anywhere in the grants line" sh -c '! sed -n 5p "$1" | grep -qE "Write|Edit|NotebookEdit|Skill|Agent|Bash\((git|gh|rm|mv|cp|mkdir|sed|touch|chmod) "' _ "$TS"
check "tutorial: the data script writes no file, commits, pushes or calls gh" sh -c '! grep -vE "^[[:space:]]*#" "$1" | grep -qE "git (add|commit|push|fetch|checkout|reset|stash)|gh |>[[:space:]]*\"?\\\$(TOP|SK|HD|ENV)|rm -|mkdir|touch |sed -i"' _ "$TD"
check "tutorial: says it is read-only and asks nothing without a real choice" sh -c 'grep -q "It is read-only" "$1" && grep -q "No question" "$1"' _ "$TS"
check "tutorial: covers the flow, the side tools, hooks, review gate, follow-ups and a next step" sh -c 'for w in "/start <issue>" /review-plan /review-code /ship /retro /checkpoint /trim /peer-review /worktree "HOOKS-MODE warn" "REVIEW-GATE sentinel" "FOLLOWUPS file=" "Pick an issue and run \`/start <number>\`"; do grep -qF -- "$w" "$1" || { echo "missing: $w"; exit 1; }; done' _ "$TS"
check "tutorial: a missing part is a line, not a stop" grep -q 'A missing part is a line, not a stop' "$TS"

# --- fixtures --------------------------------------------------------------------------------------------------------
snap() { (cd "$1" && find . -path ./.git -prune -o -type f -print | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done; git -C "$1" status --porcelain) ; }
mk() { mkdir -p "$1" && git -C "$1" init -q -b main && git -C "$1" commit -q --allow-empty -m init || exit 2; }

# 1. Nothing installed at all: every part reports missing, exit 0.
E="$T_TMP/empty"; mk "$E"
run bash "$TD" --repo "$E"
expect 0 '^END$' "empty repo: exits 0 and reaches END"
expect_out '^SKILL start missing$' "empty repo: a missing skill is a line"
expect_out '^HOOKS-ENV missing$' "empty repo: missing hooks.env is a line"
expect_out '^HOOKS-CHECK missing$' "empty repo: missing hooks check is a line"
expect_out '^REVIEW-GATE missing$' "empty repo: missing ship.env is a line"
expect_out '^FOLLOWUPS file=missing open=0$' "empty repo: missing follow-ups file is a line"

# 2. Skills and ship installed, hooks scripts present but hooks.env missing, no follow-ups file.
F="$T_TMP/partial"; mk "$F"
mkdir -p "$F/.claude/skills" "$F/.claude/hooks"
for s in start review-code ship trim tutorial; do mkdir -p "$F/.claude/skills/$s" && echo "x" > "$F/.claude/skills/$s/SKILL.md"; done
mkdir -p "$F/.claude/skills/my-own" && echo x > "$F/.claude/skills/my-own/SKILL.md"
printf 'BASE_BRANCH=main\nREVIEW_GATE=sentinel\n' > "$F/.claude/skills/ship/ship.env"
cp "$T_ROOT"/hooks/*.sh "$F/.claude/hooks/" || exit 2
git -C "$F" add -A && git -C "$F" commit -qm install || exit 2
BEFORE="$(snap "$F")"
run bash "$TD" --repo "$F"
expect 0 '^END$' "no hooks.env: exits 0 and reaches END"
expect_out '^HOOKS-ENV missing$' "no hooks.env: said in one line"
expect_out '^HOOK protected-file-guard installed mode=n/a$' "no hooks.env: installed hooks listed, mode unknown"
expect_out '^HOOKS-CHECK-LINE HOOKS-RESULT hooks-check FAIL' "no hooks.env: the installed hooks check runs and its result is relayed"
expect_out '^REVIEW-GATE sentinel$' "ship.env's REVIEW_GATE is read"
expect_out '^SKILL trim installed$' "an installed side tool is listed"
expect_out '^SKILL peer-review missing$' "a missing side tool is listed as missing"
expect_out '^SKILL-OTHER my-own$' "the repository's own skill is listed apart"
refute_out '^SKILL-OTHER tutorial$' "the tutorial does not list itself"
expect_out '^FOLLOWUPS file=missing open=0$' "no follow-ups file: said in one line"
check "no hooks.env: the script changed nothing in the repository" test "$BEFORE" = "$(snap "$F")"

# 3. Warn mode and a follow-ups file in the onboarding's format.
printf 'HOOKS_MODE=warn\nPROTECTED_FILES_FILE=.claude/protected-files.txt\nCOMMIT_CHECK_CMD=\nCOMMIT_CHECK_TIMEOUT_SECS=60\n' > "$F/.claude/hooks/hooks.env"
: > "$F/.claude/protected-files.txt"
mkdir -p "$F/docs/notes" && printf '# HumanMaxxing follow-ups\n\nProposals, not filed.\n\n## Fill the lint check\n\nThe change.\n\n## Switch the guards on\n\nThe change.\n' > "$F/docs/notes/humanmaxxing-follow-ups.md"
mkdir -p "$F/.claude/skills/retro" && printf 'TRACKER=none\n' > "$F/.claude/skills/retro/retro.env"
git -C "$F" add -A && git -C "$F" commit -qm more || exit 2
BEFORE="$(snap "$F")"
run bash "$TD" --repo "$F"
expect 0 '^END$' "warn mode: exits 0"
expect_out '^HOOKS-MODE warn warn$' "warn mode is read from hooks.env"
expect_out '^HOOK commit-check installed mode=warn$' "the commit check follows HOOKS_MODE"
expect_out '^HOOK pending-question-reprint installed mode=always$' "the reprint has no mode"
expect_out '^COMMIT-CHECK-CMD empty$' "an empty commit check is reported"
expect_out '^TRACKER none$' "the tracker is read from retro.env"
expect_out '^FOLLOWUPS file=docs/notes/humanmaxxing-follow-ups.md open=2$' "the follow-ups file is found wherever the docs root is"
expect_out '^FOLLOWUP 1 Fill the lint check$' "the first open follow-up comes first"
expect_out '^FOLLOWUP 2 Switch the guards on$' "every open follow-up is listed"
check "warn mode: the script changed nothing in the repository" test "$BEFORE" = "$(snap "$F")"

# 3b. start's ISSUE_CMD (its Values block), and a follow-ups file in an older shape is never a confident zero.
printf -- '---\nname: start\n---\nISSUE_CMD             — command that returns the ticket\n```\nISSUE_CMD=gh issue view\n```\n' > "$F/.claude/skills/start/SKILL.md"
printf '# Follow-ups\n\n### Fill the lint check\n- switch the guards on\n' > "$F/docs/notes/humanmaxxing-follow-ups.md"
run bash "$TD" --repo "$F"
expect_out '^ISSUE-CMD set$' "start's filled ISSUE_CMD is read from its values block, not the slot definition"
expect_out '^FOLLOWUPS file=docs/notes/humanmaxxing-follow-ups.md open=0$' "older shape: no ## items"
expect_out '^FOLLOWUPS-OTHER-ITEMS 2$' "older shape: its items are flagged, never a confident zero"
printf -- '```\nISSUE_CMD=\n```\n' > "$F/.claude/skills/start/SKILL.md"
printf '# Follow-ups\n\nProposals, not filed.\n' > "$F/docs/notes/humanmaxxing-follow-ups.md"
run bash "$TD" --repo "$F"
expect_out '^ISSUE-CMD empty$' "an empty ISSUE_CMD (no tracker) is read"
refute_out '^FOLLOWUPS-OTHER-ITEMS' "a file with no items is a real zero"
git -C "$F" checkout -q -- . || exit 2

# 4. A malformed hooks.env and an invalid mode are lines, not stops.
printf 'HOOKS_MODE=sometimes\n' > "$F/.claude/hooks/hooks.env"
run bash "$TD" --repo "$F"
expect 0 '^END$' "invalid mode: exits 0"
expect_out '^HOOKS-MODE invalid sometimes$' "an invalid mode is named (the hooks treat it as enforce)"
printf 'not a key value line\n' > "$F/.claude/hooks/hooks.env"
run bash "$TD" --repo "$F"
expect 0 '^END$' "malformed hooks.env: exits 0"
expect_out '^HOOKS-ENV malformed$' "a malformed hooks.env is said in one line"

# 5. Outside a repository: exit 2, one line.
mkdir -p "$T_TMP/norepo"
run bash "$TD" --repo "$T_TMP/norepo"
expect 2 '^NOT-A-REPO ' "outside a repository: exit 2 with one line"

t_done
