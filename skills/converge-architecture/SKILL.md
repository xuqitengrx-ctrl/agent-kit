---
name: converge-architecture
description: Audit coupling cycles and parallel drift across a codebase, then converge to one canonical design and lock it in with enforceable guardrails.
disable-model-invocation: true
---

# Converge Architecture

Companion to `improve-codebase-architecture`. Focus on system-level **coupling cycles**, **horizontal parallel drift** (competing implementations of the same responsibility), and **closed-loop convergence with enforceable guardrails**.

Reuse companion skills as single sources of truth:
- Call the Skill tool with `"axiomatic-design"` for the grounded `FR × DP` lower-triangular matrix.
- Call the Skill tool with `"codebase-design"` for module/interface/seam/adapter vocabulary, `DEEPENING.md`, and `DESIGN-IT-TWICE.md`.
- Call the Skill tool with `"grilling"` to resolve constraints after candidate selection.
- Call the Skill tool with `"domain-modeling"` lazily when sharpening glossary terms or recording load-bearing rejection ADRs.

## Process

### 1. Scope

Scope before scanning so effort lands where friction actually taxes work:

- **Targeted (default):** Use the subsystem, flow, or pain point the user named. If none was named, inspect recent `git log --oneline` to locate active hot spots.
- **Broad (opt-in):** When the user asks for a repo-wide or pre-milestone audit, scan across subsystems for horizontal canonical drift and cross-layer coupling.

Read any existing design doc, glossary (`GLOSSARY.md` / `CONTEXT.md`), and ADRs in the scoped area.

### 2. Dual-Lens Diagnosis (Read-Only)

Dispatch a fresh-context explorer subagent (or explore directly if the scope is small) across two lenses:

1. **Coupling topology:** Call the Skill tool with `"axiomatic-design"` on the scoped area to produce an evidence-grounded, permuted `FR × DP` matrix exposing **above-diagonal cycles** and **god-DP columns**.
2. **Canonical drift & shallow wrappers:** Hunt:
   - **Parallel implementations:** Multiple helpers, state owners, retry/error paths, or legacy compatibility branches serving the same semantic responsibility.
   - **Leaky seams & pass-throughs:** Shallow layers that fail the deletion test (removing the layer removes complexity rather than scattering it).
   - **Split locality:** One business rule or state invariant requiring coordinated edits across unrelated modules.

Present the findings concisely in chat:
- The reordered `FR × DP` matrix with coupling classification and brief evidence list.
- Ranked candidate cards badged `Strong`, `Worth exploring`, or `Speculative`, each stating: **Defect class** (`Coupled cycle` / `Parallel drift` / `God-DP` / `Shallow cluster`), **Files**, **Evidence**, **Canonical target**, and **Expected payoff** (locality, triangularity, or deleted surface area).
- One **Top recommendation** explaining why to tackle it first.

**Hard gate:** Stop here without proposing detailed interfaces or editing code. Ask the user: *"Which candidate do you want to converge?"*

### 3. Design & Convergence Brief

Once the user picks a candidate:

1. Call the Skill tool with `"grilling"` to surface real constraints, compatibility obligations, and tacit reasons behind the current structure.
2. Call the Skill tool with `"codebase-design"` (`DEEPENING.md` for dependency categories and seam discipline—*one adapter = hypothetical seam, two = real*; `DESIGN-IT-TWICE.md` when the target interface is non-obvious, scoring alternatives on depth, locality, and matrix triangularity).
3. If the user rejects the candidate for a load-bearing reason, offer an ADR via `"domain-modeling"` so future audits skip it.

**Completion criterion:** Present a concrete **Convergence Brief** before editing any file:
- **Target interface / canonical owner** (what becomes the single source of truth and what stays hidden behind the seam).
- **Caller inventory:** Every real caller to migrate (verified by codebase search, not estimated).
- **Deletion list:** Every superseded implementation, compatibility shim, and obsolete shallow test to remove.
- **Lock-in candidate:** The cheapest machine-checked guardrail (narrow type, import-boundary lint/test rule, or contract assertion) that prevents this exact drift from returning, or *none* if enforcement costs more than the risk.

**Hard gate:** Wait for user approval of the Convergence Brief.

### 4. Execute Closed-Loop Convergence

Only after the Convergence Brief is approved, read [`CONVERGENCE-LOOP.md`](CONVERGENCE-LOOP.md) and execute one complete closed loop end-to-end.
