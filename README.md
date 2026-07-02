# NursingHub

The largest digital community for nursing students — a cross-platform social
Q&A and study platform built with **Flutter** and **Supabase**. Students ask
and answer questions, share study material, message each other, earn points
and badges, and follow the people who help them.

Default language is **German**, with full **English** and **Arabic** (RTL)
support, switchable at any time from Settings.

## Tech stack

| Layer | Choice |
|---|---|
| Client | Flutter (Material 3, light/dark theme) |
| State management | Riverpod (`Notifier` / `FutureProvider` / `StreamProvider`) |
| Navigation | go_router (`StatefulShellRoute` bottom-nav + auth redirect guard) |
| Backend | Supabase (Postgres, Auth, Realtime, Storage, Row Level Security) |
| i18n | Flutter's ARB-based `gen-l10n` (`de`, `en`, `ar`) |

## Project structure

```
lib/
  main.dart, app.dart          # Composition root
  core/
    config/                    # Env loading (.env)
    theme/                     # Material 3 theme, medical color palette
    router/                    # go_router config + auth redirect
    providers/                 # Supabase client, locale, theme-mode
    models/                    # Shared data models (Profile, Question, ...)
    widgets/, utils/, errors/, constants/
  l10n/                        # ARB source files (app_de.arb is the template)
  features/
    auth/ profile/ home/ categories/ questions/ search/
    messages/ notifications/ points/ settings/ admin/
    each with data/ (Supabase repository) · providers/ (Riverpod) · screens/
supabase/
  migrations/0001_init.sql     # Full schema, RLS policies, triggers, storage
  seed.sql                     # Default categories + badges
  config.toml                  # Supabase CLI project config
```

Each feature follows a light Clean Architecture split: a `data` repository
talks to Supabase and maps errors to typed `Failure`s, `providers` expose
that data to the UI as Riverpod state (the ViewModel layer), and `screens`
are the View. Shared entities (`Profile`, `Question`, `Answer`, ...) live in
`core/models` since they're used across nearly every feature.

## Getting started

### 1. Prerequisites

- Flutter 3.22+ (Dart 3.4+)
- A [Supabase](https://supabase.com) project (free tier works)
- The [Supabase CLI](https://supabase.com/docs/guides/cli) if you want to run
  the schema locally instead of via the SQL editor

### 2. Set up the database

Paste `supabase/migrations/0001_init.sql` into your Supabase project's SQL
editor and run it (or `supabase db push` if you're using the CLI with this
repo linked to your project). Then run `supabase/seed.sql` to populate the
default categories and badges.

This creates:

- All tables (`profiles`, `questions`, `answers`, `comments`, `votes`,
  `follows`, `saved_posts`, `conversations`, `messages`, `notifications`,
  `badges`, `points_transactions`, `reports`, ...) with indexes.
- Row Level Security policies on every table (students can only edit their
  own content; admins/moderators can moderate; banned users can't post).
- Triggers that keep `answers_count` / `votes_count` in sync, award points
  automatically (new question, new answer, best-answer selection, votes
  received), award badges once a points threshold is crossed, and create
  in-app notifications (new answer, new message, upvote, comment reply,
  best-answer selected, new follower).
- Storage buckets: `avatars` (public), `attachments` (public, for question
  images/PDFs), `chat-media` (private, restricted to conversation
  participants).
- Realtime is enabled on `messages`, `notifications`, `answers`, `comments`.

### 3. Configure authentication

In the Supabase dashboard → Authentication:

- Enable the **Email** provider (confirmations on, so new accounts go
  through the in-app "verify your email" screen).
- Enable the **Google** provider and add your OAuth client ID/secret. For
  native Google Sign-In you'll also need a Google Cloud OAuth **Web** client
  ID (used as `GOOGLE_WEB_CLIENT_ID` below) plus Android/iOS OAuth clients
  registered with your app's package name / bundle ID and SHA-1 fingerprint.

### 4. Configure the app

```bash
cp .env.example .env
```

Fill in `.env`:

```
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_ANON_KEY=your-anon-key
GOOGLE_WEB_CLIENT_ID=your-google-oauth-web-client-id
```

### 5. Generate platform projects

This repo ships the Dart/Flutter source only (no `android/`, `ios/` folders).
Generate them once with:

```bash
flutter create . --platforms=android,ios --org com.yourcompany
```

This won't touch `lib/` or `pubspec.yaml`. After that, follow the
[Supabase Flutter Google Sign-In guide](https://supabase.com/docs/guides/auth/social-login/auth-google?platform=flutter)
to wire up the Android `google-services.json` / iOS `GoogleService-Info.plist`
equivalents (URL schemes) required by `google_sign_in`.

### 6. Install & run

```bash
flutter pub get   # also runs `flutter gen-l10n`, generating lib/l10n/gen/
flutter run
```

### 7. Create your first admin

Sign up normally in the app, then in the Supabase SQL editor:

```sql
update public.profiles set role = 'admin' where id = '<your-user-id>';
```

The admin panel becomes reachable from Settings once your profile has the
`admin` (or `moderator`) role.

## Feature coverage

- **Accounts**: email/password signup with verification, Google sign-in,
  password reset, profile with avatar/university/study year/country/points.
- **Home**: latest / most-viewed / most-active question tabs, quick search.
- **Q&A**: create questions with image/PDF attachments, tags and category;
  answers, threaded comments, upvote/downvote, best-answer selection, edit
  and soft-delete, report content.
- **Categories**: Anatomy, Physiology, Pharmacology, Pflege, Clinical
  Practice, Exams, Study, Ausbildung, Life in Germany, Jobs, General.
- **Messaging**: 1:1 conversations, realtime delivery, image/file
  attachments, typing indicator (Realtime broadcast), read state.
- **Notifications**: realtime in-app feed + unread badge, driven by DB
  triggers; mark-as-read / mark-all-as-read.
- **Points & badges**: automatic points for questions/answers/votes/best
  answers, level-up formula, threshold-based badges, global leaderboard.
- **Search**: keyword, category, and language filters.
- **Admin**: dashboard stats, user search/ban, report review with
  delete-post action, category management, broadcast notifications.
- **Settings**: language switch (de/en/ar, with RTL for Arabic), light/dark/
  system theme, logout.

## Known limitations / next steps

- Push notifications: the schema and in-app (Realtime) notification feed are
  complete; wiring a push provider (FCM/APNs) via a Supabase Edge Function
  that listens to `notifications` inserts is a natural next step, along with
  `flutter_local_notifications` for foreground display.
- Chat attachment URLs are 7-day Supabase Storage signed URLs; for
  longer-lived history, regenerate the signed URL on read instead of at
  send-time.
- No automated test suite yet — `flutter test` scaffolding should be added
  alongside CI before a production release.
- This code was written without a local Flutter/Dart toolchain available in
  this environment, so run `flutter analyze` and `flutter pub get` before
  your first build to catch anything version-drift related in the pinned
  package versions.

## Deploying to the stores

Once `android/` and `ios/` are generated (step 5) and app icons / bundle
identifiers are set, follow Flutter's standard release guides:
[Android](https://docs.flutter.dev/deployment/android) and
[iOS](https://docs.flutter.dev/deployment/ios). Remember to add your
production Supabase URL/anon key and Google OAuth redirect URLs before
submitting.
