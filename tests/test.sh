#!/usr/bin/env bash
# Simulates several cloud sessions with throwaway git repos. Needs only git and python3.
set -u
export GIT_AUTHOR_NAME=demo GIT_AUTHOR_EMAIL=d@e.x GIT_COMMITTER_NAME=demo GIT_COMMITTER_EMAIL=d@e.x
K="$(cd "$(dirname "$0")/.." && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; cd "$T"; PASS=0; FAIL=0
ck(){ if eval "$2"; then PASS=$((PASS+1)); echo "PASS $1"; else FAIL=$((FAIL+1)); echo "FAIL $1"; fi; }
hook(){ # dir arg json
 (cd $1 && CLAUDE_PROJECT_DIR=$PWD python3 .claude/hooks/channel_memory.py $2 <<<"$3"); }
git init -q --bare -b main r.git; git clone -q r.git seed 2>/dev/null; cd seed
mkdir -p src .claude; echo 'def login(): pass' > src/auth.py; echo '# My rules' > CLAUDE.md
echo '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo mine"}]}]},"model":"opus"}' > .claude/settings.json
bash $K/install.sh . website mobile-app >/dev/null; cp -r . ../once; bash $K/install.sh . website mobile-app >/dev/null
ck "installer is repeatable" "diff -r -x .git . ../once >/dev/null"
ck "keeps existing CLAUDE.md and settings" "grep -q 'My rules' CLAUDE.md && grep -q 'echo mine' .claude/settings.json && grep -q opus .claude/settings.json"
ck "installs the skill" "[ -f .claude/skills/channel-memory/SKILL.md ]"
git add -A; git commit -qm init; git push -q origin main; cd ..
cl(){ git clone -q --depth 1 file://$T/r.git $1; (cd $1; git checkout -qb claude/$1); }
cl A; cl B
O=$(hook A start '{"session_id":"a","source":"startup"}'); ck "start lists channels only" "[[ '$O' == *'#website'* && '$O' != *'## Now'* ]]"
O=$(hook A prompt '{"session_id":"a","prompt":"#website fix login, see #12"}'); ck "tag loads its channel" "[[ \"\$O\" == *'Loaded channel #website'* && \"\$O\" != *mobile-app* ]]"
O=$(hook A stop '{"session_id":"a"}'); ck "no work, no interruption" "[ -z \"\$O\" ]"
echo '# fixed' >> A/src/auth.py; O=$(hook A stop '{"session_id":"a"}'); ck "unsaved work blocks finish" "[[ \"\$O\" == *block*'memory did not'* ]]"
O=$(hook A stop '{"session_id":"a","stop_hook_active":true}'); ck "never loops" "[ -z \"\$O\" ]"
task(){ printf -- '---\ntype: Task\ntitle: %s\ndescription: %s\nchannel: %s\n---\n\nDone.\n' "$3" "$4" "$2" > $1/knowledge/tasks/$5.md; }
task A website "Fix login" "Token was never refreshed" 2026-12-17-0500-fix-login
sed -i 's/^## Now$/## Now\nLogin fixed in session A/' A/knowledge/channels/website.md
(cd A; git add -A; git commit -qm a); O=$(hook A stop '{"session_id":"a"}'); ck "committed but unpushed blocks" "[[ \"\$O\" == *push* ]]"
(cd A; git push -q origin HEAD 2>/dev/null); O=$(hook A stop '{"session_id":"a"}'); ck "saved and pushed passes" "[ -z \"\$O\" ]"
echo more >> A/src/auth.py; O=$(hook A stop '{"session_id":"a"}'); ck "second task is noticed too" "[[ \"\$O\" == *'memory did not'* ]]"
(cd A; git add -A; git commit -qm "code only"); O=$(hook A stop '{"session_id":"a"}'); ck "committed code without notes is noticed" "[[ \"\$O\" == *'memory did not'* ]]"
ck "real git index untouched" "[ -z \"\$(git -C A status --porcelain)\" ]"
# B ran in parallel on another channel
hook B start '{"session_id":"b"}' >/dev/null; hook B prompt '{"session_id":"b","prompt":"#mobile-app chart"}' >/dev/null
task B mobile-app "Add chart" "Uses lightweight charts" 2026-12-17-0501-add-chart; (cd B; git add -A; git commit -qm b; git push -q origin HEAD 2>/dev/null)
sleep 1; (cd seed; echo x > other.txt; git add -A; git commit -qm later; git push -q origin main)  # main moves on; A and B NOT merged
cl C; O=$(hook C start '{"session_id":"c"}'); ck "new session finds unmerged memory from A and B" "[[ \"\$O\" == *fix-login* && \"\$O\" == *add-chart* ]]"
O=$(hook C prompt '{"session_id":"c","prompt":"#website continue"}'); ck "C continues A's work, right channel only" "[[ \"\$O\" == *'Login fixed in session A'* && \"\$O\" == *'Fix login'* && \"\$O\" != *'Add chart'* ]]"
echo "--- what session C receives:"; echo "$O"; echo "--- $(echo "$O" | wc -c) characters"
python3 -c "
import json
print(json.dumps({'type':'assistant','message':{'usage':{'input_tokens':5,'cache_read_input_tokens':150000,'cache_creation_input_tokens':2000}}}))" > big.jsonl
(cd C; git add -A; git commit -qm c; git push -q origin HEAD 2>/dev/null)
O=$(hook C stop '{"session_id":"c","transcript_path":"'"$T"'/big.jsonl"}'); ck "big session asks for a fresh start" "[[ \"\$O\" == *152k*'#website continue'* ]]"
O=$(hook C stop '{"session_id":"c","transcript_path":"'"$T"'/big.jsonl"}'); ck "and only once" "[ -z \"\$O\" ]"
cd seed; git pull -q; git fetch -q; M=0; for b in A B C; do git merge -q --no-edit origin/claude/$b >/dev/null 2>&1 || M=1; done; ck "all three branches merge with no conflict" "[ $M = 0 ]"
cd ..; cl D; echo draft >> D/knowledge/channels/website.md; hook D start '{"session_id":"d"}' >/dev/null; ck "uncommitted notes are not overwritten" "grep -q draft D/knowledge/channels/website.md"
O=$(hook D prompt '{"session_id":"d","prompt":"#newthing hello"}'); ck "unknown channel offers to create it" "[[ \"\$O\" == *'newthing does not exist'* ]]"
O=$(hook D prompt 'garbage'); ck "bad input does not crash" "[ $? = 0 ]"
echo "passed $PASS failed $FAIL"; [ "$FAIL" = 0 ]
