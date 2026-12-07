# Closed-Loop Convergence & Lock-In

Load this procedure only after the user approves the Convergence Brief from [`SKILL.md`](SKILL.md). Every step completes inside the same pass—a refactor is incomplete while both the old and new implementations still have live callers.

## Steps

### 1. Baseline at the Seam

Establish behavioral tests against the target interface (or existing contract boundary) before changing code.

- Test observable behavior, invariants, and real failure modes through the interface.
- Follow `codebase-design`'s `DEEPENING.md`: plan to **replace** unit tests coupled to deleted shallow internals rather than stacking new tests on top of them.

### 2. Build the Canonical Target

Implement the decoupled or canonical module cleanly behind its approved interface. Preserve all agreed external contracts and data compatibility.

### 3. Exhaustive Caller Migration

Migrate **every** caller listed in the Convergence Brief to the canonical target.

- Re-search the codebase for references to the superseded implementation, helpers, types, or state keys before moving on.
- **Completion criterion:** Zero production or test callers still depend on the superseded path (excluding any explicitly approved external compatibility boundary).

### 4. Deletion Pass

Delete every superseded implementation, pass-through wrapper, unreferenced shim, dead config flag, and obsolete shallow unit test.

- Re-run the deletion test on any remaining glue layer: keep an abstraction only if deleting it would scatter real complexity across callers.

### 5. Enforceable Lock-In

Turn the newly established architectural invariant into a cheap, automated check when the drift has a real chance of recurring:

- Prefer the lightest enforcement mechanism that catches violations automatically:
  1. **Type system** (narrow discriminated union, unexported internal symbol, strict module entry point)
  2. **Boundary check** (lint import restriction, package export map, or lightweight static/contract test asserting forbidden imports or single-owner invariants)
  3. **Behavioral contract test** (fails if a competing path or cycle bypasses the canonical seam)
- Skip adding a check if the type system already makes regression impossible or if enforcement requires brittle custom machinery.

### 6. Verify & Review

- Run all applicable verification gates (typecheck, unit/contract tests, bundle/build freshness, and affected integration suites).
- Inspect the full `git diff` hunk-by-hunk to confirm zero leftover old paths, zero unrelated edits, and that every added line serves the approved Convergence Brief.
- Report: what converged, what was deleted (files/symbols/net lines), what guardrail now locks it in, and fresh verification output.
