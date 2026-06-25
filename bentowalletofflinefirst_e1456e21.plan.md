---
name: BentoWalletOfflineFirst
overview: Build the Bento Wallet Flutter app with an offline-first local database, optional Supabase cloud sync (Google auth + email + guest-local), and Gemini-powered receipt OCR + voice/manual parsing via Supabase Edge Functions.
todos:
  - id: flutter-theme-bento-ui
    content: Implement Flutter theme/tokens and the Home/Scan/Manual screens to match the `stitch_designs` bento + pastel + high-radius language.
    status: pending
  - id: supabase-schema-rls
    content: Design and apply Supabase SQL schema (profiles, transactions, budgets), RLS policies, indexes, and an RPC for atomic transaction+balance updates.
    status: pending
  - id: edge-functions-gemini
    content: Create `process-receipt` and `parse-entry` edge functions calling Gemini `gemini-flash-lite-latest` using Structured Output, plus built-in image resizing for lower token/cost.
    status: pending
  - id: offline-db-sync-auth
    content: Add local DB (Drift), auth flows (guest/email/Google), guest→account migration, and a background sync engine (LWW) to Supabase.
    status: pending
isProject: false
---

## Product decisions locked in
- **Auth modes**: Guest is **local-only initially**, then on sign-in we **migrate local data to the signed-in Supabase account**.
- **Sync conflicts**: **Last-write-wins** using `updated_at` timestamps.
- **Platforms**: Mobile-first; Flutter web is “nice to have” by keeping platform-specific camera/voice behind abstractions.

## Target architecture (offline-first)

```mermaid
flowchart TD
  User --> FlutterUI
  FlutterUI --> LocalStore
  FlutterUI --> Auth
  Auth --> SupabaseAuth
  LocalStore --> SyncEngine
  SyncEngine --> SupabaseDB
  FlutterUI --> ReceiptScan
  ReceiptScan --> EdgeProcessReceipt
  FlutterUI --> VoiceEntry
  VoiceEntry --> EdgeParseEntry
  EdgeProcessReceipt --> Gemini
  EdgeParseEntry --> Gemini
  SupabaseDB --> FlutterUI
```

- **LocalStore**: SQLite via Drift (or Isar) as the source of truth for UI speed.
- **SyncEngine**: background push/pull when signed-in; when guest→sign-in, perform one-time **migration upload**.
- **Server consistency**: server keeps authoritative `profiles.balance`, but UI balance is rendered instantly from local state and reconciled on sync.

## Supabase database schema (cloud)
Create Supabase objects (SQL migration) with **RLS** and indexes.

- `profiles`
  - `user_id uuid primary key references auth.users(id) on delete cascade`
  - `currency text not null default 'USD'`
  - `balance_cents bigint not null default 0` (use integer cents for correctness/perf)
  - `created_at timestamptz default now()`
  - `updated_at timestamptz default now()`
- `transactions`
  - `id uuid primary key default gen_random_uuid()`
  - `user_id uuid not null references auth.users(id) on delete cascade`
  - `amount_cents bigint not null` (expense negative OR store `type` and positive amount; pick one)
  - `type text not null check (type in ('income','expense'))`
  - `category text not null`
  - `merchant text`
  - `occurred_at timestamptz not null`
  - `items jsonb` (Gemini itemization)
  - `metadata jsonb` (raw gemini response, confidence, image hash, etc.)
  - `source text not null check (source in ('manual','receipt','voice'))`
  - `client_id text` (idempotency key from device)
  - `created_at timestamptz default now()`
  - `updated_at timestamptz default now()`
- `budgets`
  - `id uuid primary key default gen_random_uuid()`
  - `user_id uuid not null references auth.users(id) on delete cascade`
  - `category text not null`
  - `month date not null` (first day of month)
  - `limit_cents bigint not null`
  - `created_at timestamptz default now()`
  - `updated_at timestamptz default now()`

**RLS policies** (core idea): each table row is owned by `auth.uid()`.
- `profiles`: select/update where `user_id = auth.uid()`; insert only by the user.
- `transactions`/`budgets`: select/insert/update/delete where `user_id = auth.uid()`.

**Indexes** (performance):
- `transactions (user_id, occurred_at desc)`
- `transactions (user_id, updated_at desc)` for sync
- `budgets (user_id, month, category)` unique
- `transactions (user_id, client_id)` unique for idempotent inserts

**Balance maintenance** (atomic): prefer a Postgres RPC that does insert + balance update in one transaction.
- `rpc.apply_transaction(user_id, client_id, amount_cents, type, category, occurred_at, merchant, items, metadata, source)`
  - Inserts into `transactions` (idempotent via `client_id`)
  - Updates `profiles.balance_cents = balance_cents + delta`

## Supabase Edge Functions (Gemini)
Create two functions in `supabase/functions/`:
- `[supabase/functions/process-receipt/index.ts](supabase/functions/process-receipt/index.ts)`
  - **Input**: `{ image_base64: string }` (optionally accept `{ image_path }` later, but base64 is easiest)
  - **Model**: `gemini-flash-lite-latest`
  - **Structured Output (new Gemini API)**: use the SDK’s structured/JSON schema response mode so we rely on **minimal prompting** and lower tokens.\n+    - Response schema: `{ amount: number, category: string, merchant: string, date: string, items: Array<{name:string, price?:number, qty?:number}> }`\n+  - **Media sizing**: downscale/compress uploaded images to **medium/low** size before sending to Gemini, using the Gemini SDK’s built-in image resizing utilities (per latest docs) to reduce cost and latency.\n+  - **Output**: normalized JSON for the app review UI (plus raw metadata for debugging)
- `[supabase/functions/parse-entry/index.ts](supabase/functions/parse-entry/index.ts)`
  - **Input**: `{ text: string, currency?: string, now?: string }`
  - **Structured Output**: same response schema as receipt OCR; minimal prompt (parse intent into fields), with `source='voice'` or `manual`.

**Secrets/config**:
- `GEMINI_API_KEY` stored as Supabase secret.
- Optional `GEMINI_TIMEOUT_MS`.

**Security**:
- Require authenticated user JWT for these functions when signed-in.
- For guest/local-only we don’t call edge functions unless user is signed in (or we can allow unauth calls but that complicates abuse prevention). In v1: **AI features require sign-in** or show a “Sign in to use AI scan/voice” gate.

## Flutter app implementation plan
We’ll restructure from the default counter app into feature modules.

### Packages to add (high-level)
- **Supabase**: `supabase_flutter`
- **Auth**: `google_sign_in` (and Supabase OAuth flow), optional email/pass
- **Local DB**: `drift`, `drift_flutter`, `sqlite3_flutter_libs`, `path_provider`
- **State mgmt**: `flutter_riverpod` (or Bloc; Riverpod fits well)
- **Camera/scan**: `camera` + `image` utilities (and `file_picker` for gallery)
- **Voice**: `speech_to_text`
- **Networking**: `http` (calling Edge Functions)

### App modules / files
- **Theme + tokens**: `[lib/ui/theme/](lib/ui/theme/)` to encode `stitch_designs/lumina_pastel/DESIGN.md` palette and typography (Plus Jakarta Sans / Manrope), 30dp+ radii, soft surfaces.
- **Auth flow**: `[lib/features/auth/](lib/features/auth/)`
  - Guest local-only start
  - Email/password and Google sign-in
  - On sign-in success → run migration uploader (local → cloud)
- **Local data layer**: `[lib/data/local/](lib/data/local/)`
  - Drift tables mirroring `profiles`, `transactions`, `budgets`
  - Outbox table for pending mutations when signed-in
- **Sync**: `[lib/data/sync/](lib/data/sync/)`
  - Push: upload outbox (RPC preferred)
  - Pull: fetch `updated_at > lastSyncAt`
  - LWW merge: compare timestamps; update local
- **Home UI**: `[lib/features/home/](lib/features/home/)`
  - Hero balance “554.8” layout
  - Daily/Monthly/Yearly toggle
  - 4-bar bento chart with **dashed** budget background (CustomPainter)
  - “Today” bento feed cards with pastel icon circles
- **Add expense (manual)**: `[lib/features/transactions/add_manual/](lib/features/transactions/add_manual/)` based on `stitch_designs/manual_input/code.html`
- **Receipt scan**: `[lib/features/scan/](lib/features/scan/)` based on `stitch_designs/ai_scanner_flow/code.html`
  - Capture image → call `process-receipt` → show “Review Scan” bento grid → confirm
  - On confirm: write local transaction immediately, enqueue sync
- **Voice FAB**: shared red/glassmorphic FAB; triggers speech-to-text → calls `parse-entry` when signed-in → shows review sheet → confirm

### Web “nice to have” guardrails
- Keep camera + speech behind interfaces (e.g., `ScanService`, `VoiceService`) with mobile implementations.
- For web: fall back to file upload for receipt images; disable speech if unsupported.

## Execution steps (what we’ll do in order)
1. **Flutter foundation (start here)**: theming/tokens, navigation shell, core bento components, then Home screen layout matching `stitch_designs/home_screen/code.html`.
2. **Manual entry UI**: New Expense screen matching `stitch_designs/manual_input/code.html` (local-only write path first).
3. **Scanner UI**: Viewfinder → processing overlay → review scan UI matching `stitch_designs/ai_scanner_flow/code.html` (wireframe the API call boundaries but keep it mocked initially).
4. **Voice UI**: red Voice FAB + bottom sheet review (mocked initially).
5. **Add Supabase project scaffold** in repo (`supabase/` folder), and write the SQL migration for schema + RLS + RPC.
6. **Implement Edge Functions** `process-receipt` + `parse-entry` using Gemini **Structured Output** + image resizing + strict validation.
7. **Local DB + repositories**: Drift schema + CRUD + computed balance.
8. **Auth**: guest start, Google auth, email/pass, and **guest→signed-in migration**.
9. **SyncEngine**: push/pull, LWW merge, idempotency keys.
10. **Wire UI to real data**: scanner/voice confirm → local insert → outbox → sync → cloud.

## Notes / assumptions
- We’ll store money as **integer cents** everywhere.
- In v1, to prevent abuse and keep things simple, **Gemini features require sign-in** (guest can still do manual entries offline).