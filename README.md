# agent-kit

Personal global engineering rules (`AGENTS.md`) and a curated, cross-harness stack of portable agent skills for **Codex**, **Antigravity** (including T3 Code profiles), and **Claude Code**.

## Layout

```text
agent-kit/
├── AGENTS.md          # Universal global engineering rules
├── PROVENANCE.md      # Upstream sources, pinned SHAs, licenses, and local edits
├── skills/            # 40 portable skills (flat skills/<name>/SKILL.md)
└── scripts/
    ├── sync.ps1       # Windows: junctions skills + syncs AGENTS.md
    └── sync.sh        # macOS/Linux: symlinks skills + syncs AGENTS.md
```

## Quick Setup (New Machine)

### Windows (PowerShell)
```powershell
git clone https://github.com/xuqitengrx-ctrl/agent-kit.git "$HOME\.agent-kit"
& "$HOME\.agent-kit\scripts\sync.ps1"
```

### macOS / Linux
```bash
git clone https://github.com/xuqitengrx-ctrl/agent-kit.git ~/.agent-kit
bash ~/.agent-kit/scripts/sync.sh
```

> **T3 Code Antigravity profiles:** `sync.ps1` / `sync.sh` automatically updates `AGENTS.md` in any existing `~/.t3/userdata/providers/antigravity/<hash>/` profile. To share the same skill links across T3 Antigravity profiles, junction/symlink `<profile>/config/skills` to `~/.gemini/config/skills`.

### Skills-only via `npx skills`
Because all skills live under `skills/<name>/SKILL.md`, you can also install selectively with:
```bash
npx skills add xuqitengrx-ctrl/agent-kit
```

## Updating Across Machines

```powershell
# Windows
git -C "$HOME\.agent-kit" pull
& "$HOME\.agent-kit\scripts\sync.ps1"
```

```bash
# macOS / Linux
git -C ~/.agent-kit pull && bash ~/.agent-kit/scripts/sync.sh
```

### How sync stays safe
- **Single source of truth:** Skills are linked directly from `~/.agent-kit/skills/<name>` into `~/.agents/skills`, `~/.claude/skills`, `~/.codex/skills`, and `~/.gemini/config/skills` via Windows directory junctions / POSIX symlinks.
- **Machine-local skills are untouched:** Any private, work-specific, or harness-local skills already in those folders are never modified or removed.
- **Removed repo skills prune cleanly:** If a skill is removed from `agent-kit/skills/`, re-running `sync` removes dead links that pointed into `agent-kit/skills/`.
- **`AGENTS.md` stays clean online:** Sync writes `AGENTS.md` to `~/.codex/AGENTS.md`, `~/.gemini/AGENTS.md`, and existing T3 Antigravity profiles. If a local `AGENTS.md` already has a machine-managed `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` block, sync preserves that local block while keeping the repo copy pure. `~/.claude/CLAUDE.md` is not modified.
- **Optional flags:** `-SkillsOnly` / `-AgentsOnly` (PowerShell) or `--skills-only` / `--agents-only` (bash).

## Included Skills (40)

- **Adversarial review, verification & code archaeology (`backnotprop/pstack`, 17):**
  `arena`, `benchmark-checklist`, `blast-radius`, `bro`, `correct`, `create-verification-skill`, `how`, `in-your-own-words`, `interrogate`, `maintain-verification-skill`, `reframe`, `sharpen`, `teach`, `technical-writing`, `typescript-best-practices`, `unslop`, `why`
- **Upstream design, TDD & debugging (`mattpocock/skills`, 13):**
  `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `grill-me`, `grilling`, `improve-codebase-architecture`, `pr`, `prototype`, `research`, `setup-ts-deep-modules`, `tdd`, `writing-for-agents`
- **UI & accessibility (3):**
  `better-accessibility`, `improve-ui`, `gemini-frontend-design`
- **Personal workflow & architecture (7):**
  `axiomatic-design`, `converge-architecture`, `chat-polish`, `herdr`, `relay-start`, `relay-end`, `relay-scaffold`

See [PROVENANCE.md](PROVENANCE.md) for upstream attributions, pinned commits, licenses, and local edits.
