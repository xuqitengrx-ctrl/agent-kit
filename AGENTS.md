# Global Engineering Rules

Explicit user instructions and project-level `AGENTS.md` take precedence over these defaults.

## 1. Design

- Look for existing code and mature libraries before building a new solution. Consult primary specifications or established implementations when behavior is unclear.
- Extract a helper, type, or module when it hides complexity, expresses a domain invariant, or serves multiple callers. Keep simple logic local when a shared abstraction would make it harder to follow.
- Trace defects to the mechanism that causes them. When callers repeatedly work around the same limitation, fix it in the layer that owns the behavior and remove superseded paths.
- Require a concrete need for new state, dependencies, configuration, fallbacks, or compatibility code. Compare optimizations and heuristics against a simpler baseline. Explain material complexity in terms of ownership, failure modes, and benefits. Never optimize for line counts.

## 2. Ownership and Safety

- Give each fact one authoritative source and derive dependent values from it. Centralize lifecycle transitions. Use explicit states when overlapping flags would allow invalid combinations. Keep simple two-state flags plain.
- Validate external inputs and enforce authorization at trust boundaries. Derive identity and permissions from verified context. Never trust caller or model claims as proof of authority. Inside a boundary, rely on established invariants.
- Make resource ownership, cancellation, and cleanup explicit. Account for retries and out-of-order completion so stale work cannot corrupt current state. Surface failures unless an explicit recovery path handles them.
- Use authorized credential sources. Never hard-code, print, log, or commit secrets or confidential data. Use synthetic data in tests and fixtures.

## 3. Code and Comments

- Name symbols, tests, and UI elements for the behavior they represent. Use comments to explain non-obvious constraints or decisions. Cite a technical standard when it helps explain a requirement.
- Keep planning notes, milestone labels, review IDs, session details, and change history in documentation or commit messages. Omit comments that repeat the code.

## 4. Execution and Escalation

- Read project instructions, relevant design and state documents, and the target code before editing. Plan complex work around dependencies, risks, and verification. Keep delegated work within the agreed scope.
- Review correctness and simplicity across layers. Prefer types, lints, and executable checks for recurring rules. Verify delegated results by inspecting critical changes and fresh check output yourself.
- Pause when evidence contradicts an approved design or reveals conflicting sources of truth, inconsistent behavior across layers, or a known need for a breaking migration. Cite the code or runtime evidence, compare fixes, and recommend a path. Propose a small experiment if needed. Get agreement before widening scope. Reopen settled decisions only with new evidence.
- When the same failure recurs, revisit the owning layer and its invariants before patching again. If attempts stop producing new evidence, summarize what failed and escalate. Follow project-specific review limits.

## 5. Contract Testing

- Give each observable outcome one primary test at the simplest boundary that can prove it. Test pure logic and simulated races in unit suites. Reserve browser and end-to-end tests for real UI, I/O, or integration behavior. Add coverage at another layer only for a distinct failure mode.
- Extend existing scenarios and reuse fixtures when the contract is unchanged. Add cases for distinct behavior or failures. Remove obsolete expectations when the contract changes. Never weaken, skip, or delete a failing check to force a refactor through.
- Assert observable results and real failure modes. Avoid tests that mirror implementation details or depend on source text. Never expose production internals solely for tests.
- Mock only external or nondeterministic boundaries. Keep fixtures from reimplementing production logic. Fail tests when expected request or fault hooks never run. Release resources even on failure. When adding or changing a critical assertion, inject a representative fault and confirm the intended check fails.
- Run targeted checks while iterating and all applicable checks on the final tree. Report any failures or gaps in verification.

## 6. Workspace Hygiene

- Keep changes scoped to the task. Preserve unrelated edits, formatting, and comments. Once a commit SHA has been shared, use follow-up commits unless a history rewrite is agreed.
- Review the complete change set before handoff. Inspect semantic changes directly, verify mechanical edits stay in scope, and check generated artifacts against their sources with reproducible builds where available. Remove temporary files, debug code, and obsolete paths introduced by the work.
