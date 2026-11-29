#!/usr/bin/env bash
# Установщик Ghalghai Mode (PaydaDosh) для macOS / Linux (Claude Code / Codex / Antigravity)
set -euo pipefail

DEST_ROOT="${HOME}/.ghalghai-mode"
CLAUDE_SKILL_DIR="${HOME}/.claude/skills/ghalghai-mode"
AGENTS_SKILL_DIR="${HOME}/.agents/skills/ghalghai-mode"
AGY_SKILL_DIR="${HOME}/.gemini/antigravity/skills/ghalghai-mode"
CLAUDE_SETTINGS="${HOME}/.claude/settings.json"

update_claude_hooks() {
  local mode="$1"
  python3 - "$CLAUDE_SETTINGS" "$DEST_ROOT/hooks/play_hook.py" "$mode" <<'PY'
import json, shutil, sys
from pathlib import Path

settings_path = Path(sys.argv[1])
dest_hook = sys.argv[2]
mode = sys.argv[3]
events = ["SessionStart", "SessionEnd", "UserPromptSubmit", "PreToolUse", "Stop", "PostToolUseFailure", "Notification"]

if not settings_path.exists():
    if mode == "uninstall":
        sys.exit(0)
    settings_path.parent.mkdir(parents=True, exist_ok=True)
    data = {}
else:
    shutil.copy2(settings_path, str(settings_path) + ".ghalghai.bak")
    try:
        data = json.loads(settings_path.read_text(encoding="utf-8"))
    except Exception:
        data = {}

hooks = data.setdefault("hooks", {})
for ev in events:
    arr = hooks.get(ev, [])
    arr = [
        block for block in arr
        if not any("ghalghai-mode" in str(h.get("command", "")) for h in block.get("hooks", []))
    ]
    if mode == "install":
        arr.append({"hooks": [{"type": "command", "command": f'python3 "{dest_hook}" {ev}'}]})
    if arr:
        hooks[ev] = arr
    elif ev in hooks:
        del hooks[ev]

if not hooks and "hooks" in data:
    del data["hooks"]

settings_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
PY
}

if [[ "${1:-}" == "--uninstall" ]]; then
  update_claude_hooks uninstall
  rm -rf "$DEST_ROOT" "$CLAUDE_SKILL_DIR" "$AGENTS_SKILL_DIR" "$AGY_SKILL_DIR"
  echo "Ӏадика хийла! Ghalghai Mode и его хуки полностью удалены."
  exit 0
fi

SRC_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$DEST_ROOT/sounds" "$DEST_ROOT/hooks" "$CLAUDE_SKILL_DIR" "$AGENTS_SKILL_DIR" "$AGY_SKILL_DIR"

cp "$SRC_ROOT/phrases.json" "$DEST_ROOT/phrases.json"
cp "$SRC_ROOT/hooks/play_hook.py" "$DEST_ROOT/hooks/play_hook.py"
chmod +x "$DEST_ROOT/hooks/play_hook.py"

for sd in "$CLAUDE_SKILL_DIR" "$AGENTS_SKILL_DIR" "$AGY_SKILL_DIR"; do
  cp "$SRC_ROOT/skills/ghalghai-mode/SKILL.md" "$sd/SKILL.md"
done

shopt -s nullglob
for f in "$SRC_ROOT"/sounds/*.mp3; do
  cp "$f" "$DEST_ROOT/sounds/"
done

if [[ "${1:-}" != "--no-hooks" ]]; then
  update_claude_hooks install
fi

python3 "$DEST_ROOT/hooks/play_hook.py" SessionStart || true

echo ""
echo "Моаршал да хьога! Ghalghai Mode (PaydaDosh) установлен и активирован:"
echo "  Аудиопак (75 MP3) : ${DEST_ROOT}/sounds"
echo "  Claude Code       : ${CLAUDE_SKILL_DIR}/SKILL.md + хуки в ~/.claude/settings.json"
echo "  Codex / Agents    : ${AGENTS_SKILL_DIR}/SKILL.md"
echo "  Antigravity       : ${AGY_SKILL_DIR}/SKILL.md"
echo ""
echo "Управление: python3 ${DEST_ROOT}/hooks/play_hook.py [last|mute|unmute|mode spicy|demo win]"
echo "Удаление  : bash install.sh --uninstall"
