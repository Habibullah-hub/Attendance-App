# DECISIONS — Marvella ERP / SYK Duty

## 2026-12-13 — Adopt Master Build Directive v4.0
- **Context:** Owner supplied v4.0 with Android-first, free-tools, autonomous phased execution and evidence-gated release rules.
- **Options considered:** Continue v3.0 workflow unchanged; replace v3.0; merge v3.0 requirements with v4.0 operating controls.
- **Choice:** Merge v4.0 operating controls into the existing v3.0 functional scope. v4.0 governs execution, safety gates and audit-first sequence; v2.0/v3.0 retain the full ERP feature scope.
- **Rationale:** Preserves all requested modules while enforcing phone-only workflows, no-cost guardrails, CI-first, documentation, and stop-and-ask boundaries.
- **Safety:** No production DB migration, data change, secret rotation, irreversible action, or paid resource is authorized by this decision.

## 2026-12-13 — Audit before further implementation
- **Context:** v4.0 §2 requires full database audit with no changes.
- **Choice:** Perform catalog/row-count/RLS/grant/function inspection read-only and record findings in AUDIT.md.
- **Rationale:** Establish current baseline and expose privilege risks before adding modules.
