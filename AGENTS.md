# Global Engineering Rules

Project-level `AGENTS.md` and explicit user instructions take precedence when repository conventions differ.

## 1. Simplest Sound Design (No AI Slop)
- **Reuse before rebuilding**: Search existing code and mature libraries before writing new machinery.
- **Structure must earn its keep**: Extract a helper, type, or module only when it hides non-trivial complexity behind a simpler interface, names a domain invariant, or serves multiple real callers. Keep single-caller logic direct; readable duplication costs less than a premature configurable wrapper.
- **Root-cause fixes over layered patches**: Diagnose the underlying mechanism from primary code/specs rather than patching symptoms or copying cargo-cult patterns. When existing structure forces repeated workarounds, obscures ownership, or makes a fix or review pass grow complex, step back and simplify or cleanly replace the underlying mechanism instead of layering shadow state, extra sync flags, patch-on-patch guards, branches, shims, or compatibility paths around superseded code. Delete dead paths rather than keeping them "just in case."
- **No speculative or unproven machinery**: Add state, options, caching, heuristics, fallback paths, or backward compatibility only for a concrete requirement or measured bottleneck. Verify optimizations and heuristics against the simpler baseline, and remove additions that do not measurably earn their complexity. Judge changes by clarity, correctness, and maintainability—never by artificial line caps or terse golfing.

## 2. Trust Boundaries, Ownership & Safety
- **Explicit states over implicit flag soup**: Model multi-step lifecycles, modes, or phases with one explicit state field (e.g., a tagged union or enum carrying only that state's valid data) and centralize transitions in one owner, rather than inferring state from overlapping booleans or sentinel values. Keep simple two-state flags plain.
- **Single source of truth**: Compute derived values from one authoritative source instead of storing and manually syncing duplicate copies.
- **Validate at trust boundaries; trust internal state**: Validate inputs, parse external payloads, and enforce authorization strictly at system boundaries (user input, network/LLM responses, file/DB I/O, config). Inside internal modules, rely on types and established invariants rather than repeating defensive null/type guards at every hop.
- **Authorized identity over caller claims**: Derive identity and permissions from verified transport/context, never from model- or caller-supplied arguments.
- **Explicit lifecycle, cleanup & real errors**: Make resource ownership, cancellation, cleanup, and retry/ordering behavior explicit for async work, timers, and listeners so retries or out-of-order completion cannot corrupt state. Let real failures surface clearly instead of catching and returning silent fallback values unless recovery is explicitly required.
- **Secrets stay out of code**: Never hard-code, print, log, or commit tokens, keys, credentials, or confidential data. Read secrets from the environment and use synthetic data in tests and fixtures.

## 3. Self-Explanatory Code & Comments
- **Describe the code, not the workflow**: Identifiers, code comments, test names, assertion messages, and file/UI names must explain only what the code does and its non-obvious constraints or *why*.
- **No process or history references in code**: Never reference specs, plans, stages, phases, milestones, review finding IDs, sessions, or commit history inside code comments or symbols; traceability belongs in docs and commit messages. Omit comments where clear structure already communicates intent.

## 4. Disciplined Execution & Escalation
- **Ground in current reality**: Read the project's `AGENTS.md`, relevant design/state docs (when present), and the actual target code before planning or editing. Before changing ≥3 files or steps, map the plan first; when an algorithm, format, or library choice is unclear, check primary specs or established prior art rather than guessing.
- **Verify every claim**: Never relay unverified worker output or assumptions as fact—read critical changed code and check fresh test/command output yourself.
- **Scoped delegation & LoC accounting**: Keep every delegated task strictly within the current slice—no uncalled future-slice hooks, speculative flags, or test-only production exports. Require implementation workers to report a net LoC split (`prod` vs `tests`) and justify any file or test addition over 100 net lines.
- **Lean-first reviews**: Reviewers must flag mock-heavy tests, hand-rolled mock servers, test bloat, uncalled future-slice code, test-only production exports, and layered patch-on-patch guards as must-fix, and must not request speculative tests or redundant internal guards outside the spec.
- **Stop at design surprises**: If implementation reveals an approved design or assumption is wrong in the code, pause and surface the conflict before silently changing course.
- **3-strike rule**: After three failed attempts at the same root cause, stop, summarize what was tried and why it failed, and escalate instead of thrashing.

## 5. Lean Contract Testing
- **Validation earns its cost**: Run targeted checks while iterating and full applicable gates on the final tree.
- **Test contracts with real oracles**: Focus test effort on pure gnarly logic (parsers, math, state transitions, boundaries), small regressions for real bugs, and public/end-to-end contracts—assert observable behavior, invariants, and real failure modes. Avoid or cut tests tied to private internals, mock-heavy fake-world harnesses, pass-through CRUD/glue tests, and mirror/string-anchor tests that break on harmless refactors. Never add a production interface solely to make an assertion easier, and never weaken, skip, or delete an existing failing oracle to force a refactor through.
- **Extend before adding**: When doing TDD, fixing bugs, or iterating after review, update or extend an existing scenario test in place and reuse its fixture rather than stacking duplicate test cases per round. Add a new case or file only for a genuinely distinct contract or failure mode, delete superseded tests as behavior changes, and extract shared test helpers only when 2+ suites use the same shape.
- **Sharp test hooks**: Mock only external or non-deterministic boundaries (network, LLMs, clock), and fail any request/fault hook that never triggers during its test.

## 6. Diff & Workspace Hygiene
- **Leave unrelated code untouched**: Keep edits strictly scoped to the task; preserve existing formatting and comments outside your changes.
- **Final hunk-by-hunk diff check**: Before reporting done, review the full `git diff` and verify every added line, branch, guard, helper, generated artifact, and test serves a concrete requirement. Remove leftover debug code, temporary files, and superseded paths.
