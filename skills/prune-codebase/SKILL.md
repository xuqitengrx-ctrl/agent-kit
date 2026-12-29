---
name: prune-codebase
description: Audit a codebase and its test suites for dead code, duplicated seams, and false-positive oracles, then prune safely.
disable-model-invocation: true
---

# Prune Codebase

Whole-repository (or subsystem) subtraction and oracle-truth audit. Use before a major feature or milestone to remove dead paths, duplicated implementations, speculative complexity, and low-value or broken tests while preserving real contracts.

Unlike `improve-codebase-architecture` (deepening shallow modules) and `converge-architecture` (coupling cycles and `FR × DP` matrices), this skill focuses strictly on **what can be deleted or consolidated safely and which existing test oracles lie**.

## Process

### 1. Scope & inventory

Pin the target scope (the whole repo unless the user named a subsystem). Group tracked files by `prod / tests / generated / docs` and rank files within each bucket by line count. Count generated artifacts under `generated` and skip them in line-by-line review. Count handwritten test fixtures and test tooling under `tests` and other handwritten tooling under `prod`. Ground findings against the project's `AGENTS.md`, design doc, and real runtime threat model.

### 2. Parallel read-only lenses

Run two fresh-context, read-only audits in parallel (use different model families when available to cross-check blind spots):

- **Production subtraction lens:** Find dead/unused exports, functions, parameters, styles, assets, and branches (verify dynamic lookups, template strings, and CSS/i18n construction before calling anything dead). Spot duplicated engines or validators across seams, shallow pass-throughs, speculative generality, and complexity built for a threat model the runtime does not have.
- **Test & harness contract lens:** Find cross-layer duplication (E2E re-testing invariants owned by unit suites), pure logic or simulated races trapped inside slow E2E/browser harnesses, tombstones for deleted selectors/features, mock-heavy fake-world scaffolding, and **false-positive/tautological oracles or uninvoked teardown/cleanup paths**.

### 3. Hard gate: 4-part report before editing

Cross-check both reports against primary source files and present one consolidated report before changing any code:

1. **Fix first:** Broken, false-positive, or tautological test oracles and skipped/uninvoked teardown paths (higher priority than line savings).
2. **Bucket 1 — Safe cuts:** Verified dead code, redundant wrappers, duplicated codecs/validators, and duplicate test logic with zero product or oracle loss.
3. **Bucket 2 — Scope / architectural trade-offs:** Whole subsystems, edge capabilities, or heavy verification suites where trimming surrenders a real capability or guard. State **cost to keep** (LoC + maintenance + upcoming-feature tax) versus **what is surrendered**, and wait for the owner's decision.
4. **Explicit Keep List:** Deep modules and unique real-boundary oracles that must stay intact and unweakened.

Stop at this gate until the user approves which buckets and trade-offs to execute.

### 4. Execute, verify & account

Apply only the approved fixes and cuts. Re-run all applicable build, typecheck, unit, E2E, and hygiene gates on the final tree. Re-check bundle/generated-artifact determinism where applicable.

Report:
- Exact net LoC delta vs the starting commit using the same `prod / tests / generated / docs` buckets as in step 1, separating mechanical formatting from semantic changes.
- Justification for material complexity retained or consolidated, covering ownership, new state, dependencies, failure modes, and distinct outcomes tested. Counts are descriptive. Never compress, split, or remove useful code to meet a line-count target.
- Every oracle/teardown bug fixed and every Bucket 2 item deferred.
