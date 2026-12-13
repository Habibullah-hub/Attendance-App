-- Run only after applying 20261213110000_erp_v3_hr_org_audit_foundation.sql
-- Read-only smoke checks for the v3 foundation. Any exception means a failed gate.

do $$
declare
  v_missing text;
begin
  select string_agg(t, ', ') into v_missing
  from unnest(array[
    'erp_departments','erp_teams','erp_employee_details','erp_employee_documents',
    'erp_emergency_contacts','erp_shift_templates','erp_leave_types',
    'erp_leave_balances','erp_audit_events'
  ]) as t
  where not exists (
    select 1 from pg_class c
    join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relname=t and c.relkind='r' and c.relrowsecurity
  );
  if v_missing is not null then
    raise exception 'RLS/table check failed: %', v_missing;
  end if;

  if has_table_privilege('anon','public.erp_departments','SELECT')
    or has_table_privilege('anon','public.erp_teams','SELECT')
    or has_table_privilege('anon','public.erp_employee_details','SELECT')
    or has_table_privilege('anon','public.erp_employee_documents','SELECT')
    or has_table_privilege('anon','public.erp_emergency_contacts','SELECT')
    or has_table_privilege('anon','public.erp_shift_templates','SELECT')
    or has_table_privilege('anon','public.erp_leave_types','SELECT')
    or has_table_privilege('anon','public.erp_leave_balances','SELECT')
    or has_table_privilege('anon','public.erp_audit_events','SELECT') then
    raise exception 'Anonymous role unexpectedly has SELECT on a v3 tenant table';
  end if;

  if has_table_privilege('authenticated','public.erp_audit_events','UPDATE')
    or has_table_privilege('authenticated','public.erp_audit_events','DELETE') then
    raise exception 'Audit table is not append-only for authenticated role';
  end if;

  if not exists (
    select 1 from pg_trigger
    where tgname='erp_audit_chain_insert' and not tgisinternal
  ) or not exists (
    select 1 from pg_trigger
    where tgname='erp_audit_no_update' and not tgisinternal
  ) then
    raise exception 'Audit chain / append-only triggers are missing';
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid='public.erp_company_members'::regclass
      and conname='erp_company_members_role_check'
      and pg_get_constraintdef(oid) like '%manager%'
      and pg_get_constraintdef(oid) like '%warehouse%'
      and pg_get_constraintdef(oid) like '%cashier%'
  ) then
    raise exception 'Expanded company role vocabulary was not installed';
  end if;
end;
$$;

select
  'PASS: v3 foundation tables have RLS; anon has no SELECT; audit is append-only; role vocabulary expanded.'
  as verification_result;

-- Cross-tenant verification must be run with two real authenticated test users
-- in separate companies; do not simulate this by setting a client-supplied company_id.
-- For each user, query each v3 table and prove the other company's rows are invisible.
