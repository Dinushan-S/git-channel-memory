#!/usr/bin/env bash
# Usage: bash install.sh /path/to/repo channel1 channel2 ...
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
command -v python3 >/dev/null || { echo "Python 3 is required."; exit 1; }
REPO="${1:?Usage: bash install.sh /path/to/repo channel1 channel2 ...}"; shift
cd "$REPO"; git rev-parse --git-dir >/dev/null
[ $# -gt 0 ] || set -- general
for c in "$@"; do [[ "$c" =~ ^[a-z][a-z0-9-]{1,40}$ ]] || { echo "Bad channel name: $c (use a-z, 0-9 and -)"; exit 1; }; done
mkdir -p .claude/hooks .claude/skills/channel-memory knowledge/channels knowledge/tasks knowledge/decisions
cp "$HERE/files/channel_memory.py" .claude/hooks/channel_memory.py
cp "$HERE/skills/channel-memory/SKILL.md" .claude/skills/channel-memory/SKILL.md
[ -f knowledge/index.md ] || printf -- '---\nokf_version: "0.2"\n---\n\n# Project memory\n' > knowledge/index.md
for c in "$@"; do
  f="knowledge/channels/$c.md"; [ -f "$f" ] && continue
  printf -- '---\ntype: Channel\ntitle: %s\ndescription: Current state of the %s channel.\n---\n\n## Goal\n\n## Now\n\n## Next\n\n## Rules\n' "$c" "$c" > "$f"
  echo "* [$c](channels/$c.md) - Current state of the $c channel." >> knowledge/index.md
done
touch knowledge/tasks/.gitkeep knowledge/decisions/.gitkeep
python3 - "$HERE/files/CLAUDE.section.md" <<'P'
import json, re, sys
from pathlib import Path
s = Path(".claude/settings.json")
d = json.loads(s.read_text()) if s.exists() else {}
hooks = d.setdefault("hooks", {})
for event, arg, t in (("SessionStart", "start", 300), ("UserPromptSubmit", "prompt", 30), ("Stop", "stop", 60)):
    rows = hooks.setdefault(event, [])
    if not any("channel_memory.py" in json.dumps(r) for r in rows):
        rows.append({"hooks": [{"type": "command", "timeout": t,
            "command": f'python3 "$CLAUDE_PROJECT_DIR"/.claude/hooks/channel_memory.py {arg}'}]})
d.setdefault("autoCompactWindow", 200000)
s.write_text(json.dumps(d, indent=2) + "\n")
c = Path("CLAUDE.md"); section = Path(sys.argv[1]).read_text()
text = c.read_text() if c.exists() else ""
pat = re.compile(r"<!-- channel-memory:start -->.*?<!-- channel-memory:end -->\n?", re.S)
c.write_text(pat.sub(lambda _: section, text) if pat.search(text) else (text.rstrip() + "\n\n" if text.strip() else "") + section)
P
echo "Installed. Channels: $*"; echo "Next: git add .claude knowledge CLAUDE.md && git commit -m 'Add channel memory' && git push"
