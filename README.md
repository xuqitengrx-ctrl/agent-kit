# agent-kit

Personal global engineering rules (`AGENTS.md`) and a curated, cross-harness stack of portable agent skills for **Codex**, **Kimi Code**, and **Antigravity** (including T3 Code profiles).

## Layout

```text
agent-kit/
├── .githooks/         # Sync committed rules after local Git operations
├── AGENTS.md          # Universal global engineering rules
├── PROVENANCE.md      # Upstream sources, pinned SHAs, licenses, and local edits
├── skills/            # 38 portable skills (flat skills/<name>/SKILL.md)
└── scripts/
    ├── sync.ps1       # Windows: links skills, writes Antigravity skills.json, syncs AGENTS.md
    └── sync.sh        # macOS/Linux: symlinks skills, writes Antigravity skills.json, syncs AGENTS.md
```

## Quick Setup (New Machine)

### Windows (PowerShell)
```powershell
git clone https://github.com/xuqitengrx-ctrl/agent-kit.git "$HOME\.agent-kit"
& "$HOME\.agent-kit\scripts\sync.ps1"
```

### macOS / Linux
Skill sync requires Python 3 to merge Antigravity settings safely. Without it, use `--agents-only` to sync just the rules.

```bash
git clone https://github.com/xuqitengrx-ctrl/agent-kit.git ~/.agent-kit
bash ~/.agent-kit/scripts/sync.sh
```

> **T3 Code Antigravity profiles:** `sync.ps1` / `sync.sh` automatically syncs `AGENTS.md`, ensures `<profile>/config/skills` links to `~/.gemini/config/skills` (for Antigravity-local real skill directories), and writes `skills.json` in `~/.gemini/config/` and each `~/.t3/userdata/providers/antigravity/<hash>/config/` pointing to `~/.agent-kit/skills` and `~/.agents/skills` using resolved absolute paths.

### Skills-only via `npx skills`
Because all skills live under `skills/<name>/SKILL.md`, you can also install selectively with:
```bash
npx skills add xuqitengrx-ctrl/agent-kit
```

## Automatic rule sync

A full sync enables `core.hooksPath=.githooks` in this clone. Existing hook files or a custom hooks path take precedence. The partial sync flags leave Git configuration alone. Only enable hooks in a trusted checkout because they run code from the checked-out branch.

After a commit, merge (including a fast-forward pull), or rebase, Git runs the rules-only sync through Bash, included with Git for Windows. It preserves local CodeGraph blocks and skips a modified or staged `AGENTS.md`. Hook failures do not undo Git operations. Fix the error and rerun rules-only sync. To disable automatic sync in this clone, run `git config --local core.hooksPath .git/hooks`.

## Updating Across Machines

Pull on each machine to receive remote changes. Run a full sync once to enable hooks on existing clones and again when skills or profiles change.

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
- **Single source of truth:** Skills are linked directly from `~/.agent-kit/skills/<name>` into `~/.agents/skills` and `~/.codex/skills` via Windows directory junctions / POSIX symlinks. For Antigravity (which skips child directory junctions inside `skills/` on Windows), `sync` configures `skills.json` with resolved absolute paths to `./skills/` and `~/.agents/skills/` instead of placing child links in `~/.gemini/config/skills`.
- **Local skills:** Sync keeps custom entries in `skills.json` and real skill directories under `~/.gemini/config/skills`. In `~/.agents/skills` and `~/.codex/skills`, it replaces same-name directories with links. Move any conflicting local skills before syncing.
- **Kimi Code** reads shared rules from `~/.agents/AGENTS.md` and skills from `~/.agents/skills/`. No Kimi-specific copy is needed.
- **Antigravity migration:** Sync removes legacy skill links under `~/.gemini/config/skills` only after the global and all existing T3 profile configurations succeed. If a configuration fails, fix the error and rerun sync. Earlier configuration updates can remain in place.
- **Removed repo skills prune cleanly:** If a skill is removed from `agent-kit/skills/`, re-running `sync` removes dead links that pointed into `agent-kit/skills/`.
- **`AGENTS.md` stays clean online:** Sync writes `AGENTS.md` to `~/.agents/AGENTS.md`, `~/.codex/AGENTS.md`, `~/.gemini/AGENTS.md`, and existing T3 Antigravity profiles. If a local `AGENTS.md` already has a machine-managed `<!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END -->` block, sync preserves that local block while keeping the repo copy pure.
- **Optional flags:** `-SkillsOnly` / `-AgentsOnly` (PowerShell) or `--skills-only` / `--agents-only` (bash).

## Included Skills (38)

- **Adversarial review, verification & code archaeology (`backnotprop/pstack`, 17):**
  `arena`, `benchmark-checklist`, `blast-radius`, `bro`, `correct`, `create-verification-skill`, `how`, `in-your-own-words`, `interrogate`, `maintain-verification-skill`, `reframe`, `sharpen`, `teach`, `technical-writing`, `typescript-best-practices`, `unslop`, `why`
- **Upstream design, TDD & debugging (`mattpocock/skills`, 13):**
  `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `grill-me`, `grilling`, `improve-codebase-architecture`, `pr`, `prototype`, `research`, `setup-ts-deep-modules`, `tdd`, `writing-for-agents`
- **UI & accessibility (3):**
  `better-accessibility`, `improve-ui`, `gemini-frontend-design`
- **Personal workflow & architecture (5):**
  `axiomatic-design`, `converge-architecture`, `relay-start`, `relay-end`, `relay-scaffold`

See [PROVENANCE.md](PROVENANCE.md) for upstream attributions, pinned commits, licenses, and local edits.
