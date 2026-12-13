# PROGRESS — Marvella ERP / SYK Duty

**Last updated:** 2026-12-13  
**Working branch:** `feature/erp-v3-foundation`  
**Target for review:** `preview/erp-modules` via Draft PR #4  
**Production branch:** `main` — untouched by this workstream.

## Phase status

- [In Progress] Phase 0 — v4.0 operating controls and baseline audit
  - [x] Read current database catalog and table list
  - [x] Capture exact row counts for 22 base tables plus 1 view, including private admin table
  - [x] Inventory columns/types/nullability/defaults
  - [x] Inventory current RLS policies
  - [x] Inventory SECURITY DEFINER functions, search_path and EXECUTE grants
  - [x] Identify table grants and data-loss risks
  - [x] Inspect recursive Git tree: no `.github/workflows/` directory or workflow files exist
  - [x] Verify finance view security_invoker and definition
  - [ ] Run real two-tenant isolation tests
  - [ ] Obtain owner approval before any production permission/migration change
- [In Progress] Phase 1 — secure organization/HR foundation
  - [x] Draft additive migration and smoke-test SQL in feature branch
  - [ ] Staging migration and tests (blocked: staging branch may incur cost; do not create without price/approval)
  - [ ] Employee documents private storage policies
  - [ ] HR/shift/leave UI wiring and workflow tests
- [Not Started] Phase 2 — Payroll + double-entry Finance
- [Not Started] Phase 3 — Inventory + Purchasing + Sales/POS
- [Not Started] Phase 4 — CRM + Projects
- [Not Started] Phase 5 — AI Assistant server-side security/usage limits
- [Not Started] Phase 6 — Reports + localization
- [Not Started] Phase 7 — Security hardening + Android E2E + backup/restore
- [Not Started] Phase 8 — Production deployment + evidence pack

## Blockers
1. **Critical DB privilege risk:** authenticated has TRUNCATE on 20 of 21 public base tables including attendance and payroll-related tables. RLS does not prevent TRUNCATE. No remediation applied; owner approval is required before changing live grants.
2. **CI status unknown:** checked `.github/workflows/ci.yml` path was not found; inspect full workflows directory and latest runs.
3. **Staging cost gate:** no Supabase staging branch created; verify free alternative or exact price before any paid action.
4. **Tenant test gap:** only one company/member currently exists; cross-tenant test needs two controlled test tenants/users.
5. **CI:** workflow run lookups for the feature commit returned no runs for push or pull_request; CI is not configured; no workflow files or runs exist.

## Next 3 tasks
1. Add a minimal GitHub Actions CI workflow on the feature branch (HTML/SQL/static checks only) and get its first run green before feature coding.
2. Verify finance view and review SECURITY DEFINER functions/grants; document exact fixes.
3. Present the TRUNCATE permission finding and request approval before any live grant change; meanwhile continue only safe read-only review.
