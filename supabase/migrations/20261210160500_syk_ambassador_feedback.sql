-- Dedicated feedback inbox for the SYK AI Ambassador.
-- Public visitors submit through a server-side Edge Function only.
-- Authenticated reads are restricted to the existing ERP super-admin check.

create table if not exists public.syk_ambassador_feedback (
  id uuid primary key default gen_random_uuid(),
  visitor_name text,
  message text not null,
  created_at timestamptz not null default now(),
  constraint syk_ambassador_feedback_name_length
    check (visitor_name is null or char_length(visitor_name) <= 80),
  constraint syk_ambassador_feedback_message_length
    check (char_length(message) between 5 and 1500)
);

create index if not exists syk_ambassador_feedback_created_at_idx
  on public.syk_ambassador_feedback (created_at desc);

alter table public.syk_ambassador_feedback enable row level security;
revoke all on table public.syk_ambassador_feedback from anon, authenticated;
grant select on table public.syk_ambassador_feedback to authenticated;
grant insert, select on table public.syk_ambassador_feedback to service_role;

drop policy if exists "Only ERP super admins can read ambassador feedback"
  on public.syk_ambassador_feedback;
create policy "Only ERP super admins can read ambassador feedback"
  on public.syk_ambassador_feedback
  for select
  to authenticated
  using ((select private.is_erp_super_admin()));
