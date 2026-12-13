# Marvella ERP / SYK Duty — Database Audit (v4.0 First Task)

**Audit date:** 2026-12-13  
**Project:** Supabase `MY-DUTY-ERP` (`niwbglycphcieilbjnpa`)  
**Repository:** `Habibullah-hub/Attendance-App`  
**Audited database:** current connected project, read-only inspection  
**Scope:** catalog metadata, exact table counts, RLS flags/policies, role grants, SECURITY DEFINER functions  
**Change policy:** No database object, row, policy, grant, key, or setting was changed during this audit.

## Executive summary

- 22 base tables inspected across `public` and `private`; all 22 report RLS enabled.
- 1 public view (`erp_finance_summary`) is accessible to authenticated users; its security-invoker option must be verified before relying on it.
- No `anon` SELECT privilege was found on the inspected public/private relations.
- **CRITICAL: authenticated has TABLE TRUNCATE privilege on almost every public table**, including `attendance`, `employees`, `pay_rates`, payroll-adjacent data and financial/business tables. TRUNCATE is not filtered by RLS. This is a data-loss exposure and must be removed in a separately approved security migration after owner review.
- Several SECURITY DEFINER functions use `search_path=public, private, auth` rather than an empty path. They require hardening review. Trigger helper functions also show PUBLIC EXECUTE grants.
- The database currently has one company, one company member, one group and one group member. Legacy employees, attendance, overtime, pay_rates and legacy audit_log each currently contain zero rows.
- A recursive Git tree inspection of the audited branch contains no `.github/workflows/` directory or workflow files. CI status is therefore **not verified**, not green.

## A. Database inventory — exact row counts

Counts were obtained with explicit `count(*)` queries against each relation on the connected project.

| Schema | Table / view | Kind | Columns | Exact rows |
|---|---|---:|---:|---:|
| private | erp_admins | table | 2 | 1 |
| public | attendance | table | 6 | 0 |
| public | audit_log | table | 7 | 0 |
| public | employees | table | 10 | 0 |
| public | erp_approvals | table | 11 | 0 |
| public | erp_branches | table | 7 | 0 |
| public | erp_companies | table | 13 | 1 |
| public | erp_company_members | table | 4 | 1 |
| public | erp_customers | table | 8 | 0 |
| public | erp_finance_summary | view | 5 | n/a — view |
| public | erp_finance_transactions | table | 11 | 0 |
| public | erp_group_members | table | 4 | 1 |
| public | erp_groups | table | 5 | 1 |
| public | erp_inventory_products | table | 10 | 0 |
| public | erp_leave_requests | table | 12 | 0 |
| public | erp_sales_invoice_items | table | 8 | 0 |
| public | erp_sales_invoices | table | 14 | 0 |
| public | erp_stock_movements | table | 10 | 0 |
| public | erp_suppliers | table | 8 | 0 |
| public | erp_work_schedules | table | 10 | 0 |
| public | overtime | table | 5 | 0 |
| public | pay_rates | table | 8 | 0 |
| public | syk_ambassador_feedback | table | 4 | 0 |

### A1. Full column inventory

Types use PostgreSQL catalog type names. `NN` = NOT NULL; `NULL` = nullable. Defaults are shown where present.

- `private.erp_admins`: `user_id uuid NN`; `created_at timestamptz NN DEFAULT now()`.
- `public.attendance`: `id uuid NN DEFAULT gen_random_uuid()`; `employee_id uuid NN`; `work_date date NN`; `status text NN`; `notes text NULL`; `created_at timestamptz NN DEFAULT now()`.
- `public.audit_log`: `id int8 NN`; `actor_user_id uuid NULL`; `action text NN`; `table_name text NN`; `record_id text NULL`; `details jsonb NN DEFAULT '{}'`; `created_at timestamptz NN DEFAULT now()`.
- `public.employees`: `id uuid NN DEFAULT gen_random_uuid()`; `auth_user_id uuid NULL`; `display_name text NN`; `active bool NN DEFAULT true`; `created_at timestamptz NN DEFAULT now()`; `group_id uuid NULL`; `phone text NULL`; `worker_type text NN DEFAULT 'general'`; `job_title text NULL`; `skills text NULL`.
- `public.erp_approvals`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `module text NN`; `record_id uuid NULL`; `requested_by uuid NN DEFAULT auth.uid()`; `assigned_to uuid NULL`; `status text NN DEFAULT 'pending'`; `decision_note text NULL`; `decided_by uuid NULL`; `decided_at timestamptz NULL`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_branches`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `name text NN`; `code text NULL`; `address text NULL`; `active bool NN DEFAULT true`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_companies`: `id uuid NN DEFAULT gen_random_uuid()`; `name text NN`; `slug text NN`; `created_by uuid NN`; `currency_code text NN DEFAULT 'SAR'`; `timezone text NN DEFAULT 'Asia/Riyadh'`; `active bool NN DEFAULT true`; `created_at timestamptz NN DEFAULT now()`; `legacy_group_id uuid NULL`; `country_code text NULL`; `locale text NN DEFAULT 'en'`; `tax_registration_number text NULL`; `fiscal_year_start_month int2 NN DEFAULT 1`.
- `public.erp_company_members`: `company_id uuid NN`; `user_id uuid NN`; `role text NN`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_customers`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `name text NN`; `phone text NULL`; `email text NULL`; `address text NULL`; `notes text NULL`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_finance_summary` (view): `company_id uuid`; `currency_code text`; `income_total numeric`; `expense_total numeric`; `transaction_count int8`.
- `public.erp_finance_transactions`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `transaction_type text NN`; `category text NN`; `amount numeric NN`; `currency_code text NN DEFAULT 'SAR'`; `transaction_date date NN DEFAULT CURRENT_DATE`; `description text NULL`; `reference_no text NULL`; `created_by uuid NN DEFAULT auth.uid()`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_group_members`: `group_id uuid NN`; `user_id uuid NN`; `role text NN`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_groups`: `id uuid NN DEFAULT gen_random_uuid()`; `name text NN`; `created_by uuid NN`; `created_at timestamptz NN DEFAULT now()`; `company_id uuid NULL`.
- `public.erp_inventory_products`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `sku text NULL`; `name text NN`; `unit text NN DEFAULT 'pcs'`; `purchase_price numeric NN DEFAULT 0`; `sale_price numeric NN DEFAULT 0`; `reorder_level numeric NN DEFAULT 0`; `active bool NN DEFAULT true`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_leave_requests`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `employee_id uuid NULL`; `requested_by uuid NN DEFAULT auth.uid()`; `leave_type text NN DEFAULT 'annual'`; `start_date date NN`; `end_date date NN`; `reason text NULL`; `status text NN DEFAULT 'pending'`; `reviewed_by uuid NULL`; `reviewed_at timestamptz NULL`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_sales_invoice_items`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `invoice_id uuid NN`; `product_id uuid NULL`; `description text NN`; `quantity numeric NN`; `unit_price numeric NN`; `line_total numeric NN`.
- `public.erp_sales_invoices`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `customer_id uuid NULL`; `invoice_no text NN`; `status text NN DEFAULT 'draft'`; `issue_date date NN DEFAULT CURRENT_DATE`; `due_date date NULL`; `subtotal numeric NN DEFAULT 0`; `tax_amount numeric NN DEFAULT 0`; `total numeric NN DEFAULT 0`; `notes text NULL`; `created_by uuid NN DEFAULT auth.uid()`; `created_at timestamptz NN DEFAULT now()`; `currency_code text NN DEFAULT 'SAR'`.
- `public.erp_stock_movements`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `product_id uuid NN`; `movement_type text NN`; `quantity numeric NN`; `unit_cost numeric NN DEFAULT 0`; `movement_date date NN DEFAULT CURRENT_DATE`; `notes text NULL`; `created_by uuid NN DEFAULT auth.uid()`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_suppliers`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `name text NN`; `phone text NULL`; `email text NULL`; `address text NULL`; `notes text NULL`; `created_at timestamptz NN DEFAULT now()`.
- `public.erp_work_schedules`: `id uuid NN DEFAULT gen_random_uuid()`; `company_id uuid NN`; `employee_id uuid NULL`; `work_date date NN`; `start_time time NULL`; `end_time time NULL`; `shift_name text NULL`; `notes text NULL`; `created_by uuid NN DEFAULT auth.uid()`; `created_at timestamptz NN DEFAULT now()`.
- `public.overtime`: `id uuid NN DEFAULT gen_random_uuid()`; `employee_id uuid NN`; `work_date date NN`; `hours numeric NN`; `created_at timestamptz NN DEFAULT now()`.
- `public.pay_rates`: `id uuid NN DEFAULT gen_random_uuid()`; `employee_id uuid NN`; `effective_from date NN`; `duty_hours numeric NN`; `daily_salary numeric NN`; `overtime_rate numeric NN`; `created_at timestamptz NN DEFAULT now()`; `currency_code text NN DEFAULT 'SAR'`.
- `public.syk_ambassador_feedback`: `id uuid NN DEFAULT gen_random_uuid()`; `visitor_name text NULL`; `message text NN`; `created_at timestamptz NN DEFAULT now()`.

## B. RLS policy inventory

All listed base tables have RLS enabled. All policies below apply to `authenticated`; no policy grants `anon` access. `ALL` means all commands. `-` means no USING (INSERT) or no WITH CHECK (SELECT/DELETE) expression.

| Table | Policy | Command | USING | WITH CHECK |
|---|---|---|---|---|
| attendance | attendance own or scoped admin read | SELECT | own employee OR private.can_access_employee(employee_id) | - |
| attendance | attendance scoped admin delete | DELETE | private.can_manage_employee(employee_id) | - |
| attendance | attendance scoped admin insert | INSERT | - | private.can_manage_employee(employee_id) |
| attendance | attendance scoped admin update | UPDATE | private.can_manage_employee(employee_id) | private.can_manage_employee(employee_id) |
| audit_log | audit log super admin read | SELECT | private.is_erp_super_admin() | - |
| employees | employees own or scoped admin read | SELECT | auth_user_id=auth.uid() OR private.is_group_admin(group_id) | - |
| employees | employees scoped admin delete | DELETE | private.is_group_admin(group_id) | - |
| employees | employees scoped admin insert | INSERT | - | private.is_group_admin(group_id) |
| employees | employees scoped admin update | UPDATE | private.is_group_admin(group_id) | private.is_group_admin(group_id) |
| erp_approvals | company admins decide approvals | UPDATE | owner/admin/hr/accountant role | same role check |
| erp_approvals | company members create approvals | INSERT | - | company member AND requested_by=auth.uid() |
| erp_approvals | company members read approvals | SELECT | member AND requester/assignee OR owner/admin | - |
| erp_branches | company admins manage branches | ALL | owner/admin role | owner/admin role |
| erp_branches | company members read branches | SELECT | private.is_company_member(company_id) | - |
| erp_companies | company admins update company | UPDATE | owner/admin role | owner/admin role |
| erp_companies | company members read companies | SELECT | private.is_company_member(id) | - |
| erp_companies | company owners delete company | DELETE | owner role | - |
| erp_companies | users create own company | INSERT | - | created_by=auth.uid() |
| erp_company_members | company members read memberships | SELECT | private.is_company_member(company_id) | - |
| erp_company_members | company owners delete memberships | DELETE | owner OR admin excluding owner/admin role rows | - |
| erp_company_members | company owners insert memberships | INSERT | - | owner OR admin limited to hr/accountant/inventory_manager/sales/worker/viewer |
| erp_company_members | company owners update memberships | UPDATE | owner OR admin excluding owner/admin role rows | owner OR admin limited role check |
| erp_customers | company members read customers | SELECT | private.is_company_member(company_id) | - |
| erp_customers | sales roles manage customers | ALL | owner/admin/sales role | owner/admin/sales role |
| erp_finance_transactions | finance role read transactions | SELECT | owner/admin/accountant role | - |
| erp_finance_transactions | finance role write transactions | ALL | owner/admin/accountant role | owner/admin/accountant role |
| erp_group_members | group members visible within group | SELECT | self OR super admin OR group admin | - |
| erp_groups | groups visible to members | SELECT | super admin OR membership exists | - |
| erp_inventory_products | company members read products | SELECT | private.is_company_member(company_id) | - |
| erp_inventory_products | inventory roles manage products | ALL | owner/admin/inventory_manager | owner/admin/inventory_manager |
| erp_leave_requests | company members read leave | SELECT | member AND requester OR owner/admin/hr | - |
| erp_leave_requests | hr manage leave | UPDATE | owner/admin/hr | owner/admin/hr |
| erp_leave_requests | members request leave | INSERT | - | company member AND requested_by=auth.uid() |
| erp_sales_invoice_items | company members read invoice items | SELECT | owner/admin/sales/accountant | - |
| erp_sales_invoice_items | sales roles manage invoice items | ALL | owner/admin/sales | owner/admin/sales |
| erp_sales_invoices | company members read invoices | SELECT | owner/admin/sales/accountant | - |
| erp_sales_invoices | sales roles manage invoices | ALL | owner/admin/sales | owner/admin/sales |
| erp_stock_movements | company members read stock | SELECT | private.is_company_member(company_id) | - |
| erp_stock_movements | inventory roles manage stock | ALL | owner/admin/inventory_manager | owner/admin/inventory_manager |
| erp_suppliers | company members read suppliers | SELECT | private.is_company_member(company_id) | - |
| erp_suppliers | inventory roles manage suppliers | ALL | owner/admin/inventory_manager/accountant | same role check |
| erp_work_schedules | company members read schedules | SELECT | private.is_company_member(company_id) | - |
| erp_work_schedules | hr manage schedules | ALL | owner/admin/hr | owner/admin/hr |
| overtime | overtime own or scoped admin read | SELECT | own employee OR private.can_access_employee(employee_id) | - |
| overtime | overtime scoped admin delete | DELETE | private.can_manage_employee(employee_id) | - |
| overtime | overtime scoped admin insert | INSERT | - | private.can_manage_employee(employee_id) |
| overtime | overtime scoped admin update | UPDATE | private.can_manage_employee(employee_id) | private.can_manage_employee(employee_id) |
| pay_rates | pay rates own or scoped admin read | SELECT | own employee OR private.can_access_employee(employee_id) | - |
| pay_rates | pay rates scoped admin delete | DELETE | private.can_manage_employee(employee_id) | - |
| pay_rates | pay rates scoped admin insert | INSERT | - | private.can_manage_employee(employee_id) |
| pay_rates | pay rates scoped admin update | UPDATE | private.can_manage_employee(employee_id) | private.can_manage_employee(employee_id) |
| syk_ambassador_feedback | Only ERP super admins can read ambassador feedback | SELECT | private.is_erp_super_admin() | - |

**Policy note:** `private.erp_admins` has RLS enabled but no policy was returned. It also has no anon/authenticated SELECT table grant in the inspected grants. The `erp_finance_summary` view has authenticated SELECT; verify `security_invoker=true` and the view definition before relying on underlying-table RLS.

## C. Tables without RLS / exposed tables

- No base table in the inspected `public` or `private` schemas was found with RLS disabled.
- No inspected relation granted `SELECT` to `anon`.
- All public base tables grant authenticated SELECT, with access intended to be filtered by RLS.
- `erp_finance_summary` is a view, not a base table; it has authenticated SELECT and is not itself RLS-enabled. Its security-invoker property is a separate verification gate.
- `private.erp_admins` is RLS-enabled and not granted SELECT to anon/authenticated.

## D. SECURITY DEFINER function review

| Function | SECURITY DEFINER | search_path | Initial assessment |
|---|---:|---|---|
| private.add_company_owner() | Yes | public, private, auth | Review required: non-empty path; trigger helper; PUBLIC EXECUTE grant reported. |
| private.can_access_employee(uuid) | Yes | empty | Better hardened path; inspect grants and logic. |
| private.can_manage_employee(uuid) | Yes | empty | Better hardened path; inspect grants and logic. |
| private.has_company_role(uuid,text[]) | Yes | public, private, auth | Review required: non-empty path; PUBLIC EXECUTE grant reported. |
| private.is_company_member(uuid) | Yes | public, private, auth | Review required: non-empty path; PUBLIC EXECUTE grant reported. |
| private.is_erp_admin() | Yes | empty | Safer path; inspect grants and logic. |
| private.is_erp_super_admin() | Yes | empty | Safer path; inspect grants and logic. |
| private.is_group_admin(uuid) | Yes | empty | Safer path; inspect grants and logic. |
| private.sync_erp_group_company() | Yes | public, private, auth | Review required: non-empty path; trigger helper; PUBLIC EXECUTE grant reported. |
| private.sync_erp_group_member_to_company() | Yes | public, private, auth | Review required: non-empty path; trigger helper; PUBLIC EXECUTE grant reported. |
| public.syk_is_super_admin() | Yes | empty | Safer path; inspect grants and logic. |

Other inspected functions: `public.current_employee_id()` and `public.erp_create_invoice(...)` are SECURITY INVOKER (not SECURITY DEFINER); both have empty search_path settings.

### D1. Function grant observations

- `PUBLIC EXECUTE` is present for `private.add_company_owner()`, `private.has_company_role(uuid,text[])`, `private.is_company_member(uuid)`, `private.sync_erp_group_company()`, and `private.sync_erp_group_member_to_company()`.
- Authenticated EXECUTE is present for the employee access/manage helpers, admin helpers, and public RPCs listed in the live catalog.
- Review whether any function should be callable directly. Trigger-only functions should not have unnecessary PUBLIC EXECUTE; revoke only in a reviewed, separately approved security migration after checking trigger execution semantics and dependencies.
- SECURITY DEFINER functions must use a safe fixed search_path (prefer empty), schema-qualify all objects, minimize EXECUTE grants, and be tested with authenticated/non-member identities.

## E. CRITICAL privilege finding — RLS does not protect TRUNCATE

The live catalog reports `authenticated` has `TRUNCATE` on the following public relations:

`attendance`, `audit_log`, `employees`, `erp_approvals`, `erp_branches`, `erp_companies`, `erp_company_members`, `erp_customers`, `erp_finance_transactions`, `erp_group_members`, `erp_groups`, `erp_inventory_products`, `erp_leave_requests`, `erp_sales_invoice_items`, `erp_sales_invoices`, `erp_stock_movements`, `erp_suppliers`, `erp_work_schedules`, `overtime`, `pay_rates`.

The catalog also reports `authenticated` has `TRUNCATE` privilege on the `erp_finance_summary` view (`has_table_privilege` returned true), although PostgreSQL does not permit a normal TRUNCATE operation on a view. Treat this as an unusual grant/catalog result and verify through an execution test in a disposable staging environment; do not test against production. `employees` has SELECT, REFERENCES, TRIGGER and TRUNCATE; `syk_ambassador_feedback` has SELECT only.

**Impact:** PostgreSQL TRUNCATE is a table-level privilege and is not constrained by row-level security policies. An authenticated role with this grant may be able to empty an entire table even when RLS restricts row-level DELETE. This is incompatible with the owner's preservation requirement and is a high-priority security/data-integrity defect.

**Required remediation (NOT APPLIED):** prepare a least-privilege grant migration to revoke TRUNCATE (and unnecessary TRIGGER/REFERENCES) from `anon`, `authenticated`, and PUBLIC where applicable; confirm application write paths still work; run role tests. This requires explicit review because it changes live database permissions. No grant was changed in this audit.

## F. CI / repository operating controls

- A recursive Git tree inspection found no `.github/workflows/` directory and no GitHub Actions workflow files on the feature branch. No workflow run was found for the audited commit for either `push` or `pull_request` events.
- No CI run has been reported as green in this audit.
- The audit was read-only. No production migration was run, no secrets were rotated, and no paid resource was created.

## G. Required next steps (evidence-gated)

1. Inventory all workflow files and existing tests; establish the actual CI status before new implementation work.
2. Owner review and approval of a dedicated permission-hardening migration to remove dangerous authenticated TRUNCATE grants. Do not apply it to production without approval.
3. Verify finance view security_invoker/definition; inspect every SECURITY DEFINER body and grants; test cross-tenant reads/writes with two real test companies and all roles.
4. Commit the audit, decision log, progress tracker and handoff; then continue only after the failing security gate and CI state are understood.

## Limitations

- Exact row counts and catalog metadata were queried live on 2026-12-13; they can change after this snapshot.
- Cross-company negative tests with two real authenticated tenants were not run.
- No role-by-role API exploit test, backup restore, Android E2E, or production deployment test was performed.
- No claim is made that the full ERP is production-ready.


## B2. Exact live policy predicates (catalog snapshot)

The table in section B is a readable summary. This appendix records the catalog expressions exactly as returned by `pg_policies`.

### public.attendance — attendance own or scoped admin read
- Roles: authenticated
- Command: SELECT
- USING: `((employee_id = ( SELECT current_employee_id() AS current_employee_id)) OR private.can_access_employee(employee_id))`
- WITH CHECK: `(none)`

### public.attendance — attendance scoped admin delete
- Roles: authenticated
- Command: DELETE
- USING: `private.can_manage_employee(employee_id)`
- WITH CHECK: `(none)`

### public.attendance — attendance scoped admin insert
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `private.can_manage_employee(employee_id)`

### public.attendance — attendance scoped admin update
- Roles: authenticated
- Command: UPDATE
- USING: `private.can_manage_employee(employee_id)`
- WITH CHECK: `private.can_manage_employee(employee_id)`

### public.audit_log — audit log super admin read
- Roles: authenticated
- Command: SELECT
- USING: `private.is_erp_super_admin()`
- WITH CHECK: `(none)`

### public.employees — employees own or scoped admin read
- Roles: authenticated
- Command: SELECT
- USING: `((auth_user_id = ( SELECT auth.uid() AS uid)) OR ((group_id IS NOT NULL) AND private.is_group_admin(group_id)))`
- WITH CHECK: `(none)`

### public.employees — employees scoped admin delete
- Roles: authenticated
- Command: DELETE
- USING: `((group_id IS NOT NULL) AND private.is_group_admin(group_id))`
- WITH CHECK: `(none)`

### public.employees — employees scoped admin insert
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `((group_id IS NOT NULL) AND private.is_group_admin(group_id))`

### public.employees — employees scoped admin update
- Roles: authenticated
- Command: UPDATE
- USING: `((group_id IS NOT NULL) AND private.is_group_admin(group_id))`
- WITH CHECK: `((group_id IS NOT NULL) AND private.is_group_admin(group_id))`

### public.erp_approvals — company admins decide approvals
- Roles: authenticated
- Command: UPDATE
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text, 'accountant'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text, 'accountant'::text])`

### public.erp_approvals — company members create approvals
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `(private.is_company_member(company_id) AND (requested_by = auth.uid()))`

### public.erp_approvals — company members read approvals
- Roles: authenticated
- Command: SELECT
- USING: `(private.is_company_member(company_id) AND ((requested_by = auth.uid()) OR (assigned_to = auth.uid()) OR private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text])))`
- WITH CHECK: `(none)`

### public.erp_branches — company admins manage branches
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text])`

### public.erp_branches — company members read branches
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_companies — company admins update company
- Roles: authenticated
- Command: UPDATE
- USING: `private.has_company_role(id, ARRAY['owner'::text, 'admin'::text])`
- WITH CHECK: `private.has_company_role(id, ARRAY['owner'::text, 'admin'::text])`

### public.erp_companies — company members read companies
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(id)`
- WITH CHECK: `(none)`

### public.erp_companies — company owners delete company
- Roles: authenticated
- Command: DELETE
- USING: `private.has_company_role(id, ARRAY['owner'::text])`
- WITH CHECK: `(none)`

### public.erp_companies — users create own company
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `(created_by = auth.uid())`

### public.erp_company_members — company members read memberships
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_company_members — company owners delete memberships
- Roles: authenticated
- Command: DELETE
- USING: `(private.has_company_role(company_id, ARRAY['owner'::text]) OR (private.has_company_role(company_id, ARRAY['admin'::text]) AND (role <> ALL (ARRAY['owner'::text, 'admin'::text]))))`
- WITH CHECK: `(none)`

### public.erp_company_members — company owners insert memberships
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `(private.has_company_role(company_id, ARRAY['owner'::text]) OR (private.has_company_role(company_id, ARRAY['admin'::text]) AND (role = ANY (ARRAY['hr'::text, 'accountant'::text, 'inventory_manager'::text, 'sales'::text, 'worker'::text, 'viewer'::text]))))`

### public.erp_company_members — company owners update memberships
- Roles: authenticated
- Command: UPDATE
- USING: `(private.has_company_role(company_id, ARRAY['owner'::text]) OR (private.has_company_role(company_id, ARRAY['admin'::text]) AND (role <> ALL (ARRAY['owner'::text, 'admin'::text]))))`
- WITH CHECK: `(private.has_company_role(company_id, ARRAY['owner'::text]) OR (private.has_company_role(company_id, ARRAY['admin'::text]) AND (role = ANY (ARRAY['hr'::text, 'accountant'::text, 'inventory_manager'::text, 'sales'::text, 'worker'::text, 'viewer'::text]))))`

### public.erp_customers — company members read customers
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_customers — sales roles manage customers
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text])`

### public.erp_finance_transactions — finance role read transactions
- Roles: authenticated
- Command: SELECT
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'accountant'::text])`
- WITH CHECK: `(none)`

### public.erp_finance_transactions — finance role write transactions
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'accountant'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'accountant'::text])`

### public.erp_group_members — group members visible within group
- Roles: authenticated
- Command: SELECT
- USING: `((user_id = ( SELECT auth.uid() AS uid)) OR private.is_erp_super_admin() OR private.is_group_admin(group_id))`
- WITH CHECK: `(none)`

### public.erp_groups — groups visible to members
- Roles: authenticated
- Command: SELECT
- USING: `(private.is_erp_super_admin() OR (EXISTS ( SELECT 1 FROM erp_group_members m WHERE ((m.group_id = erp_groups.id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))`
- WITH CHECK: `(none)`

### public.erp_inventory_products — company members read products
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_inventory_products — inventory roles manage products
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'inventory_manager'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'inventory_manager'::text])`

### public.erp_leave_requests — company members read leave
- Roles: authenticated
- Command: SELECT
- USING: `(private.is_company_member(company_id) AND ((requested_by = auth.uid()) OR private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text])))`
- WITH CHECK: `(none)`

### public.erp_leave_requests — hr manage leave
- Roles: authenticated
- Command: UPDATE
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text])`

### public.erp_leave_requests — members request leave
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `(private.is_company_member(company_id) AND (requested_by = auth.uid()))`

### public.erp_sales_invoice_items — company members read invoice items
- Roles: authenticated
- Command: SELECT
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text, 'accountant'::text])`
- WITH CHECK: `(none)`

### public.erp_sales_invoice_items — sales roles manage invoice items
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text])`

### public.erp_sales_invoices — company members read invoices
- Roles: authenticated
- Command: SELECT
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text, 'accountant'::text])`
- WITH CHECK: `(none)`

### public.erp_sales_invoices — sales roles manage invoices
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'sales'::text])`

### public.erp_stock_movements — company members read stock
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_stock_movements — inventory roles manage stock
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'inventory_manager'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'inventory_manager'::text])`

### public.erp_suppliers — company members read suppliers
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_suppliers — inventory roles manage suppliers
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'inventory_manager'::text, 'accountant'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'inventory_manager'::text, 'accountant'::text])`

### public.erp_work_schedules — company members read schedules
- Roles: authenticated
- Command: SELECT
- USING: `private.is_company_member(company_id)`
- WITH CHECK: `(none)`

### public.erp_work_schedules — hr manage schedules
- Roles: authenticated
- Command: ALL
- USING: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text])`
- WITH CHECK: `private.has_company_role(company_id, ARRAY['owner'::text, 'admin'::text, 'hr'::text])`

### public.overtime — overtime own or scoped admin read
- Roles: authenticated
- Command: SELECT
- USING: `((employee_id = ( SELECT current_employee_id() AS current_employee_id)) OR private.can_access_employee(employee_id))`
- WITH CHECK: `(none)`

### public.overtime — overtime scoped admin delete
- Roles: authenticated
- Command: DELETE
- USING: `private.can_manage_employee(employee_id)`
- WITH CHECK: `(none)`

### public.overtime — overtime scoped admin insert
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `private.can_manage_employee(employee_id)`

### public.overtime — overtime scoped admin update
- Roles: authenticated
- Command: UPDATE
- USING: `private.can_manage_employee(employee_id)`
- WITH CHECK: `private.can_manage_employee(employee_id)`

### public.pay_rates — pay rates own or scoped admin read
- Roles: authenticated
- Command: SELECT
- USING: `((employee_id = ( SELECT current_employee_id() AS current_employee_id)) OR private.can_access_employee(employee_id))`
- WITH CHECK: `(none)`

### public.pay_rates — pay rates scoped admin delete
- Roles: authenticated
- Command: DELETE
- USING: `private.can_manage_employee(employee_id)`
- WITH CHECK: `(none)`

### public.pay_rates — pay rates scoped admin insert
- Roles: authenticated
- Command: INSERT
- USING: `(none)`
- WITH CHECK: `private.can_manage_employee(employee_id)`

### public.pay_rates — pay rates scoped admin update
- Roles: authenticated
- Command: UPDATE
- USING: `private.can_manage_employee(employee_id)`
- WITH CHECK: `private.can_manage_employee(employee_id)`

### public.syk_ambassador_feedback — Only ERP super admins can read ambassador feedback
- Roles: authenticated
- Command: SELECT
- USING: `( SELECT private.is_erp_super_admin() AS is_erp_super_admin)`
- WITH CHECK: `(none)`

## B3. Finance view and CI follow-up results

- `erp_finance_summary` has `reloptions = {security_invoker=true}`; view definition groups `erp_finance_transactions` by company/currency and sums income/expense. Exact current view row count: 0.
- Direct privilege verification returned: authenticated TRUNCATE = true for attendance, employees, pay_rates and finance_transactions; anon SELECT on attendance = false.
- GitHub Actions workflow run lookups for the audited feature commit returned empty run lists for both `pull_request` and `push` events. CI is **not configured / not verified green**.


## H. Repository tree observation

- The audited feature branch has no `.github/workflows/` directory, so the v4 CI-first requirement is currently unmet.
- The root tree contains both `index.html` (139,386 bytes) and `Index.html` (1 byte). Git paths are case-sensitive on Linux hosting; the one-byte uppercase file is a likely accidental duplicate and should be reviewed, not deleted without owner approval.
