# HANDOFF — Marvella ERP / SYK Duty

**Date:** 2026-12-13  
**Current phase:** Phase 0 — v4.0 read-only audit  
**Last known feature commit:** `ef331cf1137f074d655f7799af1d76e2746b094e` (before this audit documentation commit)  
**Branch:** `feature/erp-v3-foundation`  
**Draft PR:** https://github.com/Habibullah-hub/Attendance-App/pull/4

## Current state
- v4.0 is adopted as the operating directive; v2.0/v3.0 remain the functional scope.
- Database audit queries were read-only.
- Critical finding: authenticated has TRUNCATE privilege on 20 of 21 public base tables; RLS does not protect TRUNCATE.
- Several SECURITY DEFINER functions use non-empty `search_path=public, private, auth`; PUBLIC EXECUTE is granted to some trigger helper functions.
- All 22 inspected base tables have RLS enabled; no anon SELECT grants were found.
- Exact current row counts are recorded in AUDIT.md.
- No production migration, secret rotation, paid resource or irreversible action was performed.

## Open blockers
1. Owner approval is required before removing authenticated TRUNCATE grants in production.
2. GitHub Actions workflow inventory and latest CI status are not yet verified.
3. Finance summary view verified as security_invoker=true; row count is 0.
4. Cross-tenant role matrix requires two controlled tenant identities.
5. Supabase staging branch cost must be checked before creating one.

## Exact next 3 steps
1. Inventory `.github/workflows/` and inspect the latest CI/test run; fix any failing tests before coding.
2. Inspect finance view definition/options and complete SECURITY DEFINER/grant review.
3. Prepare a reviewed least-privilege SQL patch for the dangerous TRUNCATE grants, but do not apply to production until owner approval.

## Owner action required
Approve or decline the proposed production permission-hardening change after seeing the exact SQL and impact. No other routine question is needed.


Repository note: root contains `index.html` (139,386 bytes) and `Index.html` (1 byte). Review the case-sensitive duplicate; do not delete without owner approval.
