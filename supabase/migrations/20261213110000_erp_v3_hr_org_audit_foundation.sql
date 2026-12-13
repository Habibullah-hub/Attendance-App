-- Marvella ERP / SYK Duty v3.0
-- Phase 1 foundation: organization hierarchy, HR metadata, leave rules, audit chain.
-- ADDITIVE ONLY: this migration does not UPDATE or DELETE existing attendance,
-- employee, payroll, group, company, or account rows.

begin;

-- Composite tenant keys let foreign keys enforce company ownership, not just the UI.

-- Expand the company role vocabulary without changing any existing membership rows.
-- Existing role values remain valid; new roles are available for phased UI/workflow rollout.
alter table public.erp_company_members
  drop constraint if exists erp_company_members_role_check;
alter table public.erp_company_members
  add constraint erp_company_members_role_check
  check (role = any (array[
    'owner','admin','manager','hr','accountant','inventory_manager',
    'warehouse','sales','cashier','employee','worker','viewer','auditor'
  ]::text[]));

create unique index if not exists erp_branches_company_id_id_uidx
  on public.erp_branches(company_id, id);

create table if not exists public.erp_departments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  branch_id uuid,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  code text,
  description text,
  manager_user_id uuid references auth.users(id) on delete set null,
  active boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  unique (company_id, id),
  unique (company_id, name),
  foreign key (company_id, branch_id)
    references public.erp_branches(company_id, id) on delete restrict
);

create table if not exists public.erp_teams (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  department_id uuid not null,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  lead_user_id uuid references auth.users(id) on delete set null,
  active boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  unique (company_id, id),
  unique (company_id, department_id, name),
  foreign key (company_id, department_id)
    references public.erp_departments(company_id, id) on delete restrict
);

create table if not exists public.erp_employee_details (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  employee_id uuid not null references public.employees(id) on delete restrict,
  branch_id uuid,
  department_id uuid,
  team_id uuid,
  manager_employee_id uuid references public.employees(id) on delete set null,
  designation text,
  employment_type text not null default 'full_time'
    check (employment_type in ('full_time','part_time','contract','temporary','intern','seasonal')),
  joining_date date,
  probation_end_date date,
  work_email text,
  address jsonb not null default '{}'::jsonb,
  profile_metadata jsonb not null default '{}'::jsonb,
  active boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, employee_id),
  foreign key (company_id, branch_id)
    references public.erp_branches(company_id, id) on delete restrict,
  foreign key (company_id, department_id)
    references public.erp_departments(company_id, id) on delete restrict,
  foreign key (company_id, team_id)
    references public.erp_teams(company_id, id) on delete restrict
);

create table if not exists public.erp_employee_documents (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  employee_id uuid not null,
  document_type text not null check (document_type in ('contract','identity','certificate','license','other')),
  file_name text not null check (char_length(file_name) between 1 and 255),
  storage_path text not null,
  mime_type text,
  byte_size bigint check (byte_size is null or byte_size between 0 and 20971520),
  issued_on date,
  expires_on date,
  uploaded_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (company_id, employee_id)
    references public.erp_employee_details(company_id, employee_id) on delete restrict
);

create table if not exists public.erp_emergency_contacts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  employee_id uuid not null,
  contact_name text not null check (char_length(btrim(contact_name)) between 1 and 120),
  relationship text,
  phone text not null check (char_length(btrim(phone)) between 3 and 40),
  email text,
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  foreign key (company_id, employee_id)
    references public.erp_employee_details(company_id, employee_id) on delete restrict
);
create unique index if not exists erp_emergency_contacts_one_primary_uidx
  on public.erp_emergency_contacts(company_id, employee_id)
  where is_primary;

create table if not exists public.erp_shift_templates (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  branch_id uuid,
  name text not null check (char_length(btrim(name)) between 1 and 100),
  start_time time not null,
  end_time time not null,
  break_minutes integer not null default 0 check (break_minutes between 0 and 600),
  grace_minutes integer not null default 0 check (grace_minutes between 0 and 240),
  days_of_week smallint[] not null default array[1,2,3,4,5]::smallint[],
  crosses_midnight boolean not null default false,
  active boolean not null default true,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  unique (company_id, id),
  unique (company_id, name),
  check (cardinality(days_of_week) between 1 and 7),
  check (days_of_week <@ array[0,1,2,3,4,5,6]::smallint[]),
  check (crosses_midnight or end_time > start_time),
  foreign key (company_id, branch_id)
    references public.erp_branches(company_id, id) on delete restrict
);

create table if not exists public.erp_leave_types (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  name text not null check (char_length(btrim(name)) between 1 and 80),
  code text not null check (char_length(btrim(code)) between 1 and 24),
  annual_entitlement_days numeric(7,2) not null default 0 check (annual_entitlement_days >= 0),
  paid boolean not null default true,
  carry_forward_limit_days numeric(7,2) not null default 0 check (carry_forward_limit_days >= 0),
  requires_document boolean not null default false,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (company_id, id),
  unique (company_id, code)
);

create table if not exists public.erp_leave_balances (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  employee_id uuid not null,
  leave_type_id uuid not null,
  leave_year smallint not null check (leave_year between 2000 and 2200),
  opening_days numeric(7,2) not null default 0,
  accrued_days numeric(7,2) not null default 0,
  used_days numeric(7,2) not null default 0,
  adjusted_days numeric(7,2) not null default 0,
  balance_days numeric(8,2) generated always as
    (opening_days + accrued_days + adjusted_days - used_days) stored,
  updated_by uuid default auth.uid() references auth.users(id),
  updated_at timestamptz not null default now(),
  unique (company_id, employee_id, leave_type_id, leave_year),
  foreign key (company_id, employee_id)
    references public.erp_employee_details(company_id, employee_id) on delete restrict,
  foreign key (company_id, leave_type_id)
    references public.erp_leave_types(company_id, id) on delete restrict,
  check (opening_days >= 0 and accrued_days >= 0 and used_days >= 0)
);

-- Append-only, per-company hash-chained audit events. The chain is tamper-evident
-- for application roles; database owners remain trusted administrators.
create table if not exists public.erp_audit_events (
  id bigint generated always as identity primary key,
  company_id uuid not null references public.erp_companies(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete set null,
  action text not null check (char_length(btrim(action)) between 1 and 80),
  entity_table text not null check (char_length(btrim(entity_table)) between 1 and 120),
  record_id text,
  reason text,
  before_data jsonb,
  after_data jsonb,
  request_id text,
  previous_hash text,
  event_hash text not null,
  created_at timestamptz not null default now()
);
create index if not exists erp_audit_events_company_created_idx
  on public.erp_audit_events(company_id, created_at desc, id desc);

-- Enforce that legacy workforce employees are linked to the company's own group.
create or replace function private.erp_validate_employee_tenant()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_company_group uuid;
  v_employee_group uuid;
  v_manager_group uuid;
begin
  select c.legacy_group_id into v_company_group
  from public.erp_companies c where c.id = new.company_id;

  select e.group_id into v_employee_group
  from public.employees e where e.id = new.employee_id;

  if v_company_group is null or v_employee_group is distinct from v_company_group then
    raise exception 'Employee does not belong to the selected company workforce group'
      using errcode = '23514';
  end if;

  if new.manager_employee_id is not null then
    select e.group_id into v_manager_group
    from public.employees e where e.id = new.manager_employee_id;
    if v_manager_group is distinct from v_company_group then
      raise exception 'Manager must belong to the same company workforce group'
        using errcode = '23514';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists erp_employee_details_tenant_guard on public.erp_employee_details;
create trigger erp_employee_details_tenant_guard
before insert or update of company_id, employee_id, manager_employee_id on public.erp_employee_details
for each row execute function private.erp_validate_employee_tenant();

create or replace function private.erp_audit_chain_before_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_previous text;
  v_payload jsonb;
begin
  if auth.uid() is not null then
    new.actor_user_id := auth.uid();
  end if;
  new.created_at := now();
  perform pg_advisory_xact_lock(hashtextextended(new.company_id::text, 0));
  select a.event_hash into v_previous
  from public.erp_audit_events a
  where a.company_id = new.company_id
  order by a.id desc
  limit 1;
  new.previous_hash := v_previous;
  v_payload := jsonb_build_object(
    'company_id', new.company_id,
    'actor_user_id', new.actor_user_id,
    'action', new.action,
    'entity_table', new.entity_table,
    'record_id', new.record_id,
    'reason', new.reason,
    'before_data', new.before_data,
    'after_data', new.after_data,
    'request_id', new.request_id,
    'previous_hash', v_previous,
    'created_at', new.created_at
  );
  new.event_hash := encode(extensions.digest(convert_to(v_payload::text, 'UTF8'), 'sha256'), 'hex');
  return new;
end;
$$;

create or replace function private.erp_audit_reject_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'ERP audit events are append-only' using errcode = '55000';
end;
$$;

drop trigger if exists erp_audit_chain_insert on public.erp_audit_events;
create trigger erp_audit_chain_insert
before insert on public.erp_audit_events
for each row execute function private.erp_audit_chain_before_insert();

drop trigger if exists erp_audit_no_update on public.erp_audit_events;
create trigger erp_audit_no_update
before update or delete on public.erp_audit_events
for each row execute function private.erp_audit_reject_mutation();

-- RLS: every new tenant-owned table is isolated by company membership and role.
alter table public.erp_departments enable row level security;
alter table public.erp_teams enable row level security;
alter table public.erp_employee_details enable row level security;
alter table public.erp_employee_documents enable row level security;
alter table public.erp_emergency_contacts enable row level security;
alter table public.erp_shift_templates enable row level security;
alter table public.erp_leave_types enable row level security;
alter table public.erp_leave_balances enable row level security;
alter table public.erp_audit_events enable row level security;

-- Remove default API grants before granting the minimum authenticated surface.
revoke all on public.erp_departments, public.erp_teams, public.erp_employee_details,
  public.erp_employee_documents, public.erp_emergency_contacts, public.erp_shift_templates,
  public.erp_leave_types, public.erp_leave_balances, public.erp_audit_events from anon, authenticated;
grant select, insert, update, delete on public.erp_departments, public.erp_teams,
  public.erp_employee_details, public.erp_employee_documents, public.erp_emergency_contacts,
  public.erp_shift_templates, public.erp_leave_types, public.erp_leave_balances to authenticated;
grant select, insert on public.erp_audit_events to authenticated;
grant usage, select on sequence public.erp_audit_events_id_seq to authenticated;


-- Expand membership administration to the new company role vocabulary.
drop policy if exists "company members read memberships" on public.erp_company_members;
create policy "company members read memberships" on public.erp_company_members
for select to authenticated
using ((select private.is_erp_super_admin()) or (select private.is_company_member(company_id)));

drop policy if exists "company owners insert memberships" on public.erp_company_members;
create policy "company owners insert memberships" on public.erp_company_members
for insert to authenticated
with check (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner']::text[]))
  or (
    (select private.has_company_role(company_id, array['admin']::text[]))
    and role = any(array['manager','hr','accountant','inventory_manager','warehouse','sales','cashier','employee','worker','viewer','auditor']::text[])
  )
);

drop policy if exists "company owners update memberships" on public.erp_company_members;
create policy "company owners update memberships" on public.erp_company_members
for update to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner']::text[]))
  or (
    (select private.has_company_role(company_id, array['admin']::text[]))
    and role not in ('owner','admin')
  )
)
with check (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner']::text[]))
  or (
    (select private.has_company_role(company_id, array['admin']::text[]))
    and role = any(array['manager','hr','accountant','inventory_manager','warehouse','sales','cashier','employee','worker','viewer','auditor']::text[])
  )
);

drop policy if exists "company owners delete memberships" on public.erp_company_members;
create policy "company owners delete memberships" on public.erp_company_members
for delete to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner']::text[]))
  or (
    (select private.has_company_role(company_id, array['admin']::text[]))
    and role not in ('owner','admin')
  )
);

-- Departments
create policy erp_departments_read on public.erp_departments for select to authenticated
using ((select private.is_erp_super_admin()) or (select private.is_company_member(company_id)));
create policy erp_departments_insert on public.erp_departments for insert to authenticated
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_departments_update on public.erp_departments for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_departments_delete on public.erp_departments for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin']::text[])));

-- Teams
create policy erp_teams_read on public.erp_teams for select to authenticated
using ((select private.is_erp_super_admin()) or (select private.is_company_member(company_id)));
create policy erp_teams_insert on public.erp_teams for insert to authenticated
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_teams_update on public.erp_teams for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr','manager']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr','manager']::text[])));
create policy erp_teams_delete on public.erp_teams for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));

-- Employee detail records
create policy erp_employee_details_read on public.erp_employee_details for select to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr','manager']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);
create policy erp_employee_details_insert on public.erp_employee_details for insert to authenticated
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_employee_details_update on public.erp_employee_details for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_employee_details_delete on public.erp_employee_details for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin']::text[])));

-- Document metadata only; private file storage policies/bucket are a separate gated step.
create policy erp_employee_documents_read on public.erp_employee_documents for select to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);
create policy erp_employee_documents_insert on public.erp_employee_documents for insert to authenticated
with check (((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))) and uploaded_by = (select auth.uid()));
create policy erp_employee_documents_update on public.erp_employee_documents for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_employee_documents_delete on public.erp_employee_documents for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin']::text[])));

-- Emergency contacts
create policy erp_emergency_contacts_read on public.erp_emergency_contacts for select to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);
create policy erp_emergency_contacts_insert on public.erp_emergency_contacts for insert to authenticated
with check (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);
create policy erp_emergency_contacts_update on public.erp_emergency_contacts for update to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
)
with check (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);
create policy erp_emergency_contacts_delete on public.erp_emergency_contacts for delete to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);

-- Shift templates
create policy erp_shift_templates_read on public.erp_shift_templates for select to authenticated
using ((select private.is_erp_super_admin()) or (select private.is_company_member(company_id)));
create policy erp_shift_templates_insert on public.erp_shift_templates for insert to authenticated
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_shift_templates_update on public.erp_shift_templates for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_shift_templates_delete on public.erp_shift_templates for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin']::text[])));

-- Leave types and balances
create policy erp_leave_types_read on public.erp_leave_types for select to authenticated
using ((select private.is_erp_super_admin()) or (select private.is_company_member(company_id)));
create policy erp_leave_types_insert on public.erp_leave_types for insert to authenticated
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_leave_types_update on public.erp_leave_types for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_leave_types_delete on public.erp_leave_types for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin']::text[])));

create policy erp_leave_balances_read on public.erp_leave_balances for select to authenticated
using (
  (select private.is_erp_super_admin())
  or (select private.has_company_role(company_id, array['owner','admin','hr','accountant']::text[]))
  or exists (select 1 from public.employees e where e.id = employee_id and e.auth_user_id = (select auth.uid()))
);
create policy erp_leave_balances_insert on public.erp_leave_balances for insert to authenticated
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_leave_balances_update on public.erp_leave_balances for update to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])))
with check ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr']::text[])));
create policy erp_leave_balances_delete on public.erp_leave_balances for delete to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin']::text[])));

-- Audit log: company members can append only their own event; only privileged roles read it.
create policy erp_audit_events_read on public.erp_audit_events for select to authenticated
using ((select private.is_erp_super_admin()) or (select private.has_company_role(company_id, array['owner','admin','hr','accountant']::text[])));
create policy erp_audit_events_insert on public.erp_audit_events for insert to authenticated
with check (
  actor_user_id = (select auth.uid())
  and ((select private.is_company_member(company_id)) or (select private.is_erp_super_admin()))
);

commit;
