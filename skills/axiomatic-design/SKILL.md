---
name: axiomatic-design
description: Axiomatic Design (FR×DP matrix) for testing functional independence. Use when mapping requirements to code owners, checking lower-triangularity and coupling cycles, or validating subsystem boundaries during design or refactoring.
---

# Axiomatic Design

Diagnose structural coupling with Nam P. Suh's Independence Axiom: map **Functional Requirements (FRs)** to **Design Parameters (DPs)** in a matrix `{FR} = [A]{DP}` and test whether it can be permuted into a **lower-triangular matrix**.

Works on both existing codebases (DPs are concrete code owners) and greenfield designs (DPs are proposed modules or mechanisms).

## Process

### 1. Ground FRs and DPs

Extract the two domains independently so the matrix reflects real behavior rather than folder layout:

- **FRs (what must hold):** Concrete user-visible behaviors, product contracts, invariants, or API promises. Phrase each FR as a requirement independent of implementation.
- **DPs (what satisfies it):** Concrete owners—specific modules, state machines, schemas, endpoints, or storage authorities—each paired with its file path or symbol (or proposed module name during upfront design).

**Completion criterion:** Every FR states an observable requirement, every DP names a concrete owner, and any count mismatch (`|DPs| < |FRs|` indicating overloaded ownership) is noted explicitly before building the matrix.

### 2. Populate the Design Matrix

Build the `FR × DP` table. Mark cell `(FR_i, DP_j)` as `X` whenever changing `DP_j` can alter or break `FR_i`—via direct calls, shared mutable state, implicit call order, shared schemas/file formats, or async timing. Mark independent cells as `·`.

**Completion criterion:** Every `X` has a one-line **evidence entry** citing the concrete mechanism (symbol, shared state, or contract). Uncited cells are invalid.

### 3. Permute to Lower-Triangular Form

Reorder rows (FRs) and columns (DPs) to move as many `X` entries as possible onto or below the main diagonal (topological ordering of dependencies). Present the reordered matrix and classify it:

- **Uncoupled (diagonal):** Each FR maps to one DP. Full locality of change.
- **Decoupled (lower-triangular):** Acyclic layering. Below-diagonal `X` entries are healthy one-way dependencies that define the mandatory design/change order (stabilize upstream DPs first).
- **Coupled (irreducible above-diagonal `X`):** Cyclic functional coupling—editing either DP perturbs the other's FR regardless of edit order.

**Anti-gaming check:** If a subsystem that feels fragile produces a clean diagonal matrix, challenge your granularity before reporting—you likely lumped coupled requirements into one coarse FR or missed shared mutable state / implicit conventions.

### 4. Isolate Defects and Decoupling Moves

Report only concrete structural findings:

1. **Above-diagonal entries (Coupled cycles):** Name the exact loop (`FR_a ↔ DP_b ↔ FR_b ↔ DP_a`) and the shared mechanism causing feedback.
2. **Dense columns (God-DPs):** Flag any DP column hitting 3+ unrelated FRs (high blast radius / poor locality).
3. **Opaque single cells (Axiom 2 / Information content):** If a single diagonal cell still hides heavy internal state or branching complexity, note it as a module-depth issue rather than a coupling cycle.

For each defect, name the structural decoupling move (split an overloaded DP, establish one authoritative state owner, invert a dependency across a seam, or replace implicit coupling with an explicit contract). Call the Skill tool with `"codebase-design"` when designing the resulting interface or seam.
