# SYK AI Human Ambassador — Implementation Plan

## Current prototype
- Mobile-first Urdu interface in `ai-human-ambassador.html`.
- User-selected image preview; image is not uploaded to a server.
- Browser speech synthesis and optional speech recognition.
- Separate `syk-ai-ambassador` AI and `syk-ai-ambassador-advice` feedback Edge Functions are deployed. The public chat checks exact Supabase/GitHub Pages origins, request limits, short input/output caps, and basic per-isolate throttling.\n- The mobile page is served directly by `syk-ai-ambassador-app` at `https://niwbglycphcieilbjnpa.supabase.co/functions/v1/syk-ai-ambassador-app`; it calls the AI and advice functions on the same Supabase origin. If the provider key/model is unavailable, it falls back to clearly labeled demo answers. End-to-end provider success still needs a live browser test.
- Suggestions are stored in the current browser's localStorage and can be exported as JSON.
- The Ambassador page calls only its isolated AI Edge Function. It does not call ERP tables or the existing company-member AI gateway.\n- The provider key is read only from the server-side `AMBASSADOR_AI_API_KEY` secret. The frontend contains no provider key.\n- Advice is submitted through `syk-ai-ambassador-advice` into `public.syk_ambassador_feedback`; RLS permits reads only to authenticated ERP super-admins. The owner can review submissions in Supabase Table Editor / SQL Editor. No email notifications are configured.\n- Existing ERP tables and existing `erp-ai-assistant` security were not intentionally changed.

## Required production stages

### Stage 1 — Reliable project knowledge
Create a reviewed knowledge pack covering SYK Global ERP: purpose, modules, target customers, pricing assumptions, current status, limitations, roadmap, and FAQs. Every answer must distinguish implemented features from planned features.

### Stage 2 — Secure AI gateway
Implemented initial isolated gateway `syk-ai-ambassador`. It uses `AMBASSADOR_AI_API_KEY` (with optional `AMBASSADOR_AI_API_URL` and `AMBASSADOR_AI_MODEL` overrides), a fixed GitHub Pages origin, request/input/output limits, and basic in-memory per-IP throttling. It has no database tools and cannot modify ERP records. Before public release, replace in-memory throttling with durable rate limiting, add usage accounting/spending caps, confirm the actual hosting origin, and verify Gemini provider success.

### Stage 3 — Advice collection
Create a dedicated advice table with minimal fields, retention policy, spam controls, and owner-only read access. Validate and sanitize all fields server-side. Do not collect sensitive personal data. Show the visitor a clear notice before submitting. Local browser storage in the prototype is not a substitute for server delivery.

### Stage 4 — Realistic talking avatar
Use a licensed/consented portrait. A still image with CSS mouth animation is only a visual placeholder; it is not real lip-sync. Integrate a real-time avatar/lip-sync provider only after comparing free-tier limits, privacy, data retention, mobile-browser support, and ongoing costs. Do not imply the avatar is a live human.

### Stage 5 — Release gates
- Verify mobile Safari/Chrome Android, microphone permission denial, offline mode, and accessibility.
- Test prompt injection, oversized payloads, abuse/rate limiting, origin validation, and secret leakage.
- Verify advice isolation and owner-only access.
- Confirm actual hosting URL and HTTPS. A Supabase Edge Function serves the mobile preview at `https://niwbglycphcieilbjnpa.supabase.co/functions/v1/syk-ai-ambassador-app`.
- Keep this preview separate from ERP production until all checks pass.

## Release status
Preview page is deployed at `https://niwbglycphcieilbjnpa.supabase.co/functions/v1/syk-ai-ambassador-app`. AI chat and advice submission are separate Edge Functions. The dedicated feedback table has RLS enabled and only authenticated ERP super-admins can read it; public/anon table reads and inserts are denied. Provider calls and end-to-end browser behavior still require a user-side test. Email notifications, durable distributed abuse controls/usage caps, retention/deletion workflow, and real-time video avatar/lip-sync remain unimplemented.