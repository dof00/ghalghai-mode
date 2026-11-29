# Установщик Ghalghai Mode (PaydaDosh) для Windows (Claude Code / Codex / Antigravity)
param(
    [switch]$Uninstall,
    [switch]$NoHooks
)

$ErrorActionPreference = "Stop"
$DestRoot = Join-Path $HOME ".ghalghai-mode"
$ClaudeSkillDir = Join-Path $HOME ".claude\skills\ghalghai-mode"
$AgentsSkillDir = Join-Path $HOME ".agents\skills\ghalghai-mode"
$AgySkillDir = Join-Path $HOME ".gemini\antigravity\skills\ghalghai-mode"
$ClaudeSettings = Join-Path $HOME ".claude\settings.json"

# Находим рабочий python
$PyExe = "python"
if (Get-Command python -ErrorAction SilentlyContinue) {
    $PyExe = (Get-Command python).Source
}

function Update-ClaudeHooks([string]$Mode) {
    $PyScript = @"
import json, shutil
from pathlib import Path

settings_path = Path(r'$ClaudeSettings')
dest_hook = r'$($DestRoot -replace '\\','/')/hooks/play_hook.py'
events = ['SessionStart', 'SessionEnd', 'UserPromptSubmit', 'PreToolUse', 'Stop', 'PostToolUseFailure', 'Notification']

if not settings_path.exists():
    if '$Mode' == 'uninstall':
        raise SystemExit(0)
    settings_path.parent.mkdir(parents=True, exist_ok=True)
    data = {}
else:
    shutil.copy2(settings_path, str(settings_path) + '.ghalghai.bak')
    try:
        data = json.loads(settings_path.read_text(encoding='utf-8'))
    except Exception:
        data = {}

hooks = data.setdefault('hooks', {})
for ev in events:
    arr = hooks.get(ev, [])
    # Убираем прежние записи ghalghai-mode, не трогая чужие хуки
    arr = [
        block for block in arr
        if not any('ghalghai-mode' in str(h.get('command', '')) for h in block.get('hooks', []))
    ]
    if '$Mode' == 'install':
        cmd = f'python "{dest_hook}" {ev}'
        arr.append({'hooks': [{'type': 'command', 'command': cmd}]})
    if arr:
        hooks[ev] = arr
    elif ev in hooks:
        del hooks[ev]

if not hooks and 'hooks' in data:
    del data['hooks']

settings_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
"@
    $PyScript | & $PyExe -
}

if ($Uninstall) {
    Update-ClaudeHooks "uninstall"
    foreach ($d in @($DestRoot, $ClaudeSkillDir, $AgentsSkillDir, $AgySkillDir)) {
        if (Test-Path $d) { Remove-Item -Recurse -Force $d }
    }
    Write-Host "Ӏадика хийла! Ghalghai Mode и его хуки полностью удалены." -ForegroundColor Yellow
    exit 0
}

$SrcRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
foreach ($d in @($DestRoot, (Join-Path $DestRoot "sounds"), (Join-Path $DestRoot "hooks"), $ClaudeSkillDir, $AgentsSkillDir, $AgySkillDir)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

Copy-Item (Join-Path $SrcRoot "phrases.json") $DestRoot -Force
Copy-Item (Join-Path $SrcRoot "hooks\play_hook.py") (Join-Path $DestRoot "hooks\play_hook.py") -Force
@"
@echo off
"$PyExe" "$DestRoot\hooks\play_hook.py" %*
"@ | Set-Content -Path (Join-Path $DestRoot "ghalghai.cmd") -Encoding ASCII
foreach ($sd in @($ClaudeSkillDir, $AgentsSkillDir, $AgySkillDir)) {
    Copy-Item (Join-Path $SrcRoot "skills\ghalghai-mode\SKILL.md") (Join-Path $sd "SKILL.md") -Force
}
if (Test-Path (Join-Path $SrcRoot "sounds\*.mp3")) {
    Copy-Item (Join-Path $SrcRoot "sounds\*.mp3") (Join-Path $DestRoot "sounds") -Force
}

if (-not $NoHooks) {
    Update-ClaudeHooks "install"
}

# Проигрываем приветственную фразу сразу при установке!
& $PyExe (Join-Path $DestRoot "hooks\play_hook.py") SessionStart

Write-Host ""
Write-Host "Моаршал да хьога! Ghalghai Mode (PaydaDosh) установлен и активирован:" -ForegroundColor Green
Write-Host "  Аудиопак (75 MP3) : $DestRoot\sounds"
Write-Host "  Claude Code       : $ClaudeSkillDir\SKILL.md + хуки в ~/.claude/settings.json"
Write-Host "  Codex / Agents    : $AgentsSkillDir\SKILL.md"
Write-Host "  Antigravity       : $AgySkillDir\SKILL.md"
Write-Host ""
Write-Host "Для удаления в любой момент: .\install.ps1 -Uninstall" -ForegroundColor DarkGray
