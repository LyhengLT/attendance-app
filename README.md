# Attendance App — Flutter + Supabase

Mobile-first, glassmorphic attendance app for **iOS & Android**. Email/password
auth on **Supabase**; **Google + Facebook** social login via **Firebase**.
State management with **Riverpod**, navigation with **go_router**.

## Tech stack
- Flutter 3.x + Dart 3
- supabase_flutter — auth, Postgres, realtime, RLS
- firebase_auth + google_sign_in + flutter_facebook_auth — social login
- flutter_riverpod — state
- go_router — routing + role guards
- fl_chart — 7-day attendance trend
- table_calendar — leave date-range picker
- flutter_animate, google_fonts (Plus Jakarta Sans), intl

## Project structure
```
lib/
  core/        constants, theme, supabase_config, firebase_options
  models/      profile, attendance_log, leave_request
  providers/   auth, attendance, leave, admin, social_auth (Riverpod)
  router/      app_router.dart (role-based redirect)
  widgets/     glass_card, digital_clock, status_badge
  screens/
    splash_screen.dart, login_screen.dart
    employee/  shell (bottom nav), dashboard, history, leave hub, late-reason sheet
    admin/     executive dashboard, terminal (log / leave / override / directory)
supabase/
  schema.sql   tables + RLS + triggers + realtime + seed notes
```

## 1. Supabase setup
1. Create a project at supabase.com.
2. SQL Editor → run **both** files, in order:
   1. `supabase/schema.sql` — creates the `profiles`, `attendance_logs`,
      `leave_requests` tables, RLS policies (employees see only their own rows;
      admins see all), an auto-profile trigger on sign-up, and enables realtime.
   2. `supabase/schema_v2_upgrade.sql` — **required by the current app**. Adds
      office/remote mode + break tracking + location to attendance, the profile
      fields (avatar/position/phone), and the generalized `requests` table used
      by the Request Hub. The app will error on check-in and the Requests tab
      without it.
3. Authentication → Users → add a few users (or use the app). Then promote one:
   ```sql
   update public.profiles set role='admin', full_name='Admin User',
     department='Management' where email='admin@demo.com';
   ```
4. Copy your Project URL + anon key into `lib/core/supabase_config.dart`
   (or pass `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`).

## 2. Firebase setup (Google + Facebook)
> Social login goes through Firebase, but the app's data + RLS live in Supabase.
> After Firebase authenticates a social user, the app exchanges that provider
> token into a Supabase session (`signInWithIdToken`) so RLS-protected data
> works. You must therefore enable each provider in **both** consoles.

1. `dart pub global activate flutterfire_cli`
2. `flutterfire configure` — generates a real `lib/core/firebase_options.dart`
   and platform config files. (The committed one is a placeholder.)
3. Firebase console → Authentication → enable **Google** and **Facebook**.
4. Supabase dashboard → Authentication → Providers → enable **Google** and
   **Facebook**, pasting the same client IDs/secrets.
5. Android: add SHA-1/SHA-256 fingerprints in Firebase.
   iOS: add the reversed-client-id URL scheme to `Info.plist`.
   Facebook: add your Facebook App ID to `strings.xml` / `Info.plist`.

## 3. Run
```bash
flutter pub get
flutter run                       # pick a connected device
flutter run -d chrome             # web (no emulator needed)
```
Add `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` if you
are not hardcoding keys in `lib/core/supabase_config.dart`.

> **Platforms:** the repo ships `android/`, `ios/` and `web/`. To target a
> desktop, scaffold it once with e.g. `flutter create --platforms=windows .`

### First run — creating the first admin
The app has no seeded users. Sign up once in the app (email/password), then in
Supabase SQL Editor promote that account:
```sql
update public.profiles set role='admin', full_name='Admin User',
  department='Management' where email='you@example.com';
```
Sign out/in and the role guard routes you to the admin dashboard.

## Key business logic
- **Late threshold:** check-in after **09:00 device-local** → status `late`,
  which auto-triggers the "Reason for lateness" bottom sheet before saving.
- **Leave blocks check-in:** an approved leave covering today disables check-in.
- **Realtime:** admin dashboard + terminal subscribe to Supabase realtime, so
  employee status updates live.
- **Roles:** `profiles.role` (`employee` | `admin`) drives the go_router
  redirect — employees land on `/dashboard`, admins on `/admin`.

## Demo accounts (after you create them in Supabase)
| Email | Role |
|-------|------|
| admin@demo.com | admin |
| sokha@demo.com | employee |
| dara@demo.com  | employee |
