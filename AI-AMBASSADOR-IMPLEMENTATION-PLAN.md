# SYK AI Human Ambassador — Implementation Plan

## Current prototype
- Mobile-first Urdu interface in `ai-human-ambassador.html`.
- User-selected image preview; image is not uploaded to a server.
- Browser speech synthesis and optional speech recognition.
- A separate `syk-ai-ambassador` Supabase Edge Function is deployed (JWT disabled by design for public visitors; fixed GitHub Pages origin check, request limits, short input/output caps, and in-memory per-IP throttling).\n- The page calls that function for AI answers; if the provider key/model is unavailable, it falls back to clearly labeled demo answers. End-to-end provider success has not yet been verified from the hosted page.
- Suggestions are stored in the current browser's localStorage and can be exported as JSON.
- The Ambassador page calls only its isolated AI Edge Function. It does not call ERP tables or the existing company-member AI gateway.\n- The provider key is read only from the server-side `AMBASSADOR_AI_API_KEY` secret. The frontend contains no provider key.\n- Advice is submitted through the separate `syk-ai-ambassador-advice` Edge Function into `public.syk_ambassador_feedback`; table RLS allows reads only to authenticated ERP super-admins. The project owner can review submissions in Supabase Table Editor or SQL Editor. No email notifications are configured.\n- Existing ERP tables and existing `erp-ai-assistant` security were not intentionally changed.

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
Preview is deployed as a Supabase Edge Function page, with separate AI chat and advice submission functions. AI provider calls still need an end-to-end user test; web fetch verification is unavailable. Advice is stored in a dedicated table with super-admin-only reads. Email notifications, durable abuse controls/usage caps, and real-time video avatar/lip-sync remain unimplemented.