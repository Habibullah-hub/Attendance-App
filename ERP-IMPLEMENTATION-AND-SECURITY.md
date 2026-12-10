# SYK Global ERP — implementation and release checklist

This document describes the preview branch `preview/erp-modules`. The default `main` branch is intentionally unchanged.

## Implemented in the preview

- Company workspace creation and owner membership, linked to the existing workforce group.
- Company-scoped business modules: branches, customers, suppliers, products, stock movements, finance transactions, sales invoices and invoice lines.
- Attendance, overtime, pay rates, leave requests and employee schedules.
- Country, currency, timezone, locale and fiscal-year settings.
- Role-aware module/action visibility in the client.
- Atomic invoice + invoice-line creation through `erp_create_invoice`.
- Server-side company provisioning through `erp-create-company`.
- New authenticated AI gateway Edge Function: `erp-ai-assistant` (deployed; AI chat UI is now wired in the preview). The gateway enforces the configured exact Origin, requires a valid JWT and company membership, limits request size, and keeps the provider key server-side.

## AI assistant: secure activation

The Edge Function requires a valid Supabase user session and verifies that the user belongs to the requested `erp_company_members` company before contacting an AI provider. It does not use a service-role key and does not read company financial/employee records. It explicitly tells the model not to claim it performed ERP actions.

Configure these secrets in Supabase Edge Function secrets before enabling the chat UI:

- `AI_API_KEY`: provider API key (server-side only; never put this in index.html).
- `AI_API_URL`: optional OpenAI-compatible chat-completions endpoint; defaults to OpenAI.
- `AI_MODEL`: optional model name; defaults to `gpt-4o-mini`.
- `ERP_ALLOWED_ORIGIN`: exact HTTPS origin of the deployed ERP website (no path).

Until the provider key and exact origin are configured, the endpoint deliberately returns a clear configuration error. AI usage is not free by default; set provider spending limits and monitor usage. Do not promise unlimited AI.

## Security findings and completed hardening

Latest Supabase security advisor check (2026-12-10):

1. `public.syk_is_super_admin()` was reviewed and EXECUTE was revoked from PUBLIC, anon, and authenticated; only service_role can execute it now. A privilege check confirmed the result. Recheck dependent legacy admin flows before release.
2. Leaked-password protection is disabled. Enable it in Supabase Auth password security settings.
3. `private.erp_admins` has RLS enabled without policies. The private schema is not usable by anon; no direct non-postgres table grants were found in the earlier grant check. Keep it private and verify server-side function paths.
4. A live privilege check found default broad `anon` grants on public ERP tables/views. All privileges were revoked from `anon` on every public `erp_%` table/view. A follow-up check confirmed anon SELECT is false for all ERP relations while authenticated SELECT remains available for the app's RLS policies.
5. The finance summary view `erp_finance_summary` is configured with `security_invoker=true`, so underlying finance-table RLS applies to the caller.

The `private` helper functions used by RLS are SECURITY DEFINER with fixed search paths; authenticated access to the membership/role predicates is required by the policies. Trigger-only helpers are not ordinary callable endpoints. Do not expose the `private` schema in the API's exposed schemas.

Do not disable RLS or expose service-role credentials to silence warnings.

## Not yet production-ready

- Configure `AI_API_KEY` and exact `ERP_ALLOWED_ORIGIN` in Supabase Edge Function secrets; until then the chat intentionally reports that AI is not configured.
- Add durable per-user AI rate limiting and usage accounting before enabling paid/public usage.
- End-to-end test login, company isolation, every role, attendance, payroll, stock, invoices and leave approval on Android.
- Add audit trails for sensitive writes.
- Complete English/Urdu/Arabic translation QA and accessibility checks.
- Add jurisdiction-specific tax, e-invoice, VAT and payroll rules only after selecting each target country; these are not universal.
- Add purchasing, POS, payment reconciliation, recurring invoices, exports and advanced reports.
- Confirm hosting, HTTPS, backups, restore procedure, privacy policy, terms, and a real payment provider before public launch.

## Release rule

This is a preview, not a live production release. Keep the PR unmerged until the checks above pass. Frontend HTML/CSS/JavaScript delivered to a browser can be inspected; protect business logic and secrets on the server rather than claiming browser source is invisible.
