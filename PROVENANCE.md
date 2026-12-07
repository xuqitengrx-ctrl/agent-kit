# Provenance

Tracks upstream sources, pinned commits, licenses, and local edits for every skill in `skills/`.

## Upstream third-party skills

### backnotprop/pstack (17 skills)
- **Source:** https://github.com/backnotprop/pstack (standalone mirror of `cursor/plugins/pstack`)
- **Pinned commit:** `0bd986baf1396abce4fdfbf9b9fad072c9ef1c5c`
- **License:** MIT
- **Skills:** `arena`, `benchmark-checklist`, `blast-radius`, `bro`, `correct`, `create-verification-skill`, `how`, `in-your-own-words`, `interrogate`, `maintain-verification-skill`, `reframe`, `sharpen`, `teach`, `technical-writing`, `typescript-best-practices`, `unslop`, `why`
- **Invocation policy:** Preserves `disable-model-invocation: true` in `SKILL.md` and `allow_implicit_invocation: false` in `agents/openai.yaml` so none of these inflate startup context until explicitly invoked.
- **Local edits** (also marked at the top of each edited file; diff against upstream before refreshing):
  - `arena/SKILL.md`: replaced Cursor-specific model slugs (`pstack-models.mdc`, `claude-fable-*`) and `poteto-mode` routing with harness-neutral delegation guidance (`delegate_task` with `isolation: "worktree"`, `Agent`, `spawn_agent`).
  - `interrogate/SKILL.md`: replaced Cursor-specific subagent references (`interrogate reviewers`, `generalPurpose`) with harness-neutral delegation guidance.
  - `typescript-best-practices/SKILL.md`: removed dead references to omitted `principle-*` skills (`principle-type-system-discipline`, `principle-boundary-discipline`).

### mattpocock/skills (13 skills)
- **Source:** https://github.com/mattpocock/skills
- **License:** MIT (Matt Pocock)
- **Skills:** `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `grill-me`, `grilling`, `improve-codebase-architecture`, `pr`, `prototype`, `research`, `setup-ts-deep-modules`, `tdd`, `writing-for-agents`
- **Local edits:**
  - `improve-codebase-architecture/SKILL.md`: clarified that `GLOSSARY.md` and `docs/adr/` are optional (`if they exist`, infer vocabulary from the codebase when absent rather than inventing or asking for a glossary).
  - `code-review/SKILL.md`: removed the dangling `/setup-matt-pocock-skills` reference and generalized issue-fetching instructions to use the repo's issue tracker CLI or tools.

### jakubkrehel/skills (1 skill)
- **Source:** https://github.com/jakubkrehel/skills (as indexed by `ibelick/ui-skills`)
- **Pinned commit:** `672ae44ace6a`
- **License:** MIT
- **Skills:** `better-accessibility`
- **Local edits:** None.

### ibelick/skills (1 skill)
- **Source:** https://github.com/ibelick/skills (moved from `ibelick/ui-skills`)
- **Pinned commit:** `aa3806d98178`
- **License:** MIT
- **Skills:** `improve-ui`
- **Local edits:** None.

### Google Gemini frontend design (1 skill)
- **Source:** Google Gemini
- **License:** Apache-2.0
- **Skills:** `gemini-frontend-design`
- **Local edits:** None.

## Personal & first-party skills (7 skills)

- **`axiomatic-design`, `converge-architecture`**: Custom architecture & coupling-audit skills (compose with `codebase-design`, `grilling`, `domain-modeling`, and `improve-codebase-architecture`).
- **`relay-start`, `relay-end`, `relay-scaffold`**: 2-file session-relay workflow (`AGENTS.md` + `STATE.md`); upstream standalone repo at https://github.com/xuqitengrx-ctrl/relay.
- **`chat-polish`**: Naturalizing short casual workplace chat messages.
- **`herdr`**: CLI control skill for the Herdr terminal multiplexer (`HERDR_ENV=1`).
