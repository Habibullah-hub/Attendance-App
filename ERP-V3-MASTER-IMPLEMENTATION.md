# Marvella ERP / SYK Duty — Master Implementation v3.0

**Status:** Active implementation specification. **Target repository:** `Habibullah-hub/Attendance-App`. **Existing database:** Supabase `MY-DUTY-ERP` (`niwbglycphcieilbjnpa`). **Protected production branch:** `main`. **Working baseline:** `preview/erp-modules`. **This workstream:** `feature/erp-v3-foundation`.

## Governing rule
Merge the strongest requirements from the original master report and v2.0. Prefer the more detailed v2.0 where overlapping, retain useful features unique to the first report, remove duplicates, and implement server-side security. No unfinished feature may be reported as complete. Never replace the existing app or delete existing accounts, employee records, attendance, overtime, or pay-rate data.

## Non-negotiable safety
- Additive database migrations only. No `DELETE`, destructive `UPDATE`, table drops, or column drops on legacy workforce tables.
- Keep all work off `main` until release gates pass.
- Tenant identity and role are resolved from authenticated server-side membership, never trusted from client-supplied tenant/role values.
- Every tenant-owned table must have RLS, explicit minimum grants, tenant-scoped foreign keys, and cross-company negative tests.
- Private employee documents must be stored in a private bucket with company/employee-scoped object policies; database metadata alone is not file-storage completion.
- Audit events are append-only to application roles and hash-chained per company; privileged database owners remain trusted operators.
- No service-role/secret/provider keys in browser code or repository.
- No fake balances, fake metrics, placeholder actions, or unverified production claims.

## Existing implementation discovered
- The current ERP preview already has company provisioning, company membership, branches, customers, suppliers, products, stock movements, finance transactions, sales invoices/lines, leave requests, schedules, approvals, company locale/currency/timezone/tax/fiscal settings, and an authenticated AI gateway.
- Legacy tables `employees`, `attendance`, `overtime`, `pay_rates`, and `audit_log` remain present and RLS-enabled.
- Existing company-scoped tables use private membership/role helpers. Existing finance summary view uses `security_invoker=true`.
- The Supabase project currently has one company, one legacy group, and one company member. Existing legacy employee, attendance, overtime, pay-rate, and legacy audit tables returned zero rows at the pre-change baseline query. Preserve these measured baseline values and re-run checks after every migration.
- Current production blockers include unconfigured AI provider secret/origin, disabled leaked-password protection, missing durable AI usage limits, incomplete audit coverage, missing purchasing/POS/payment/report modules, locale/accessibility QA, Android E2E, and backup/restore evidence.

## Combined scope and phases
1. **Secure foundation:** tenant onboarding, company/branch/department/team hierarchy, RBAC, RLS, role matrix, subscription entitlements, append-only audit, backup/restore evidence.
2. **HR + attendance:** employee profiles/documents/emergency contacts, shifts, leave policies/accrual/approvals, self-service; preserve all legacy attendance rows.
3. **Payroll + finance:** salary components, locked payroll runs, payslips, multi-currency snapshots, chart of accounts, double-entry journals, period close, reconciliation, financial statements.
4. **Commerce:** inventory variants/UOM/barcodes/warehouses/valuation, purchasing PO→GRN→invoice→payment, POS/sales/returns/refunds, atomic stock and ledger posting, offline queue where safe.
5. **CRM + projects:** customer interactions, leads/opportunities, service tickets, projects/tasks/dependencies, notifications and activity history.
6. **AI:** authorized-data retrieval only, prompt-injection isolation, per-tenant/user limits, server-side secrets, usage accounting and spend caps.
7. **Reports + localization:** branded PDF, formatted XLSX, CSV, role-specific reports, English/Urdu/Arabic RTL/LTR, currencies, time zones, country-configurable tax rules.
8. **Hardening:** RLS matrix, XSS/CSRF/IDOR/privilege escalation tests, audit-chain verification, storage isolation, accessibility/performance.
9. **Release:** stage migration, verify before/after checksums, Android/browser E2E, backup restore, deployment evidence and actual live URL.

## Current implementation commit scope
The first v3.0 foundation migration adds organization hierarchy, employee detail/document metadata, emergency contacts, shift templates, leave types/balances, and per-company append-only audit events. It does not modify legacy attendance/account rows. Employee document file storage, self-service UI, and workflow wiring remain separate follow-up tasks and must not be represented as done.

## Release acceptance
- Cross-company access tests return zero rows for unauthorized tenants.
- Before/after counts and deterministic checksums match for all protected legacy tables.
- Payroll posts balanced journals; trial balance debits equal credits; stock movement ledger reconciles.
- PO→GRN→invoice→payment and sale→payment→return cycles are verified end-to-end.
- All role × module × table RLS tests pass.
- Android sign-in and workflows pass; English/Urdu/Arabic RTL/LTR pass.
- PDF/XLSX/CSV samples are generated and validated.
- Backup restore is executed and evidenced.
- Live URL, branch, commit, migrations, logs, test evidence, and limitations are documented.


## Foundation smoke-test harness
A read-only SQL smoke test is committed at `supabase/tests/erp_v3_foundation_smoke.sql`. Run it only after the migration has been applied to a staging database. It checks RLS activation, anon privilege denial, append-only audit privileges/triggers, and expanded company roles. It does not replace two-real-tenant negative tests or the full role × table matrix.
