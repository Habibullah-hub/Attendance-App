# SYK AI Human Ambassador — Implementation & Release Status

## Delivered preview
- Mobile-first Urdu RTL page: `ai-human-ambassador.html`.
- The page is served over HTTPS by the Supabase Edge Function:
  `https://niwbglycphcieilbjnpa.supabase.co/functions/v1/syk-ai-ambassador-app`.
- Optional local portrait preview (image is not uploaded), browser speech synthesis, and optional browser speech recognition.
- Real Gemini chat is routed through the separate `syk-ai-ambassador` Edge Function. The page contains no Gemini API key.
- Default model is `gemini-3.8-flash`; Google currently lists this model with free-tier access, subject to limits. Google says free-tier content may be used to improve products, so the UI warns visitors not to enter confidential company, employee, or customer data. Provider success still needs an actual browser test.
- A fallback demo answer appears if the provider call fails.
- Suggestions are submitted through `syk-ai-ambassador-advice` into `public.syk_ambassador_feedback`.

## Security boundaries
- The Ambassador AI and advice endpoints are separate from the company-member-only `erp-ai-assistant` function.
- Provider API key is read only from the server-side `AMBASSADOR_AI_API_KEY` secret. Never place it in HTML, GitHub, or browser storage.
- Public functions accept only the configured Supabase/GitHub Pages origins, restrict request sizes and field lengths, and apply basic in-memory/per-isolate throttling. This is a preview-level safeguard, not a durable distributed rate limiter.
- The AI endpoint has no ERP database tools and cannot read or change company records.
- Feedback table has RLS enabled. Anonymous users have no direct table read/insert privileges. Authenticated reads are limited by `private.is_erp_super_admin()`. Inserts are performed only by the server function using Supabase's server-side service key.
- Feedback contains optional name and message only. Visitors are told not to submit passwords, OTPs, or secrets.
- No email notifications are configured. The owner can review feedback in Supabase Dashboard → Table Editor → `public.syk_ambassador_feedback`.

## Database migration
- Migration file: `supabase/migrations/20261210160500_syk_ambassador_feedback.sql`.
- The dedicated table was created directly in the linked Supabase project and verified to have RLS enabled.
- Verified grants: anon cannot SELECT or INSERT; authenticated can SELECT subject to the super-admin RLS policy and cannot INSERT.

## Remaining before production
1. Test a real chat from Android Chrome and confirm the Google API key is accepted.
2. Test one advice submission and confirm it appears in the owner-only table.
3. Replace in-memory throttling with durable per-IP/per-day quotas and add usage/spending caps.
4. Define retention/deletion policy for feedback and add owner email notifications only if a secure mail provider is available.
5. Test microphone permission denial, browser compatibility, keyboard navigation, and offline behavior.
6. A realistic talking video avatar and real lip-sync require a separate provider; no paid provider has been added. Current mouth movement is only a visual animation.
7. Keep this preview separate from the ERP main branch until release tests pass.

## Current status
Preview page and three isolated Edge Functions are deployed. Feedback table and RLS are created. Existing ERP business tables and the company-member AI gateway were not modified as part of this Ambassador work. This is not yet a production release: live provider/browser testing and abuse-control hardening remain.


## Supreme PWA preview update
- Added a same-origin PWA manifest and service-worker routes to the `syk-ai-ambassador-app` Edge Function.
- Service worker caches only the Ambassador HTML shell for best-effort offline reopening; it never caches chat or advice submissions.
- Online/offline state is displayed in the page.
- Verify Android installation and offline reopening on a real device before any production release.
- Live preview: https://niwbglycphcieilbjnpa.supabase.co/functions/v1/syk-ai-ambassador-app
- Asset routes: `?asset=manifest` and `?asset=sw`.
- Still not production-grade: persistent rate limiting, provider spending caps, retention/deletion workflow, email notifications, and real-time avatar lip-sync are outstanding.
