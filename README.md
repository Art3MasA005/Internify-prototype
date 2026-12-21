# Internify — Internship & Job Platform (CSE 324 project)

Internify connects **students** with internships and jobs. Students get personalised recommendations based on their skills,
**employers** post openings and manage applicants, and an **admin** verifies employers and approves posts.
Full project description: `internify_report.pdf`.

This folder contains two ready-to-run prototypes with the same features and demo data:

| What | Where | Technology | How to run |
|---|---|---|---|
| **Web app + backend** | this folder (`index.html`, `app.js`, `styles.css`, `api/index.php`) | HTML, CSS, JavaScript, **PHP + MySQL** | deployed on Vercel, see *Backend & deployment* below |
| **Android app** | `internify_app/` | Flutter (Dart) | install `Internify-demo.apk`, or see `internify_app/README.md` |

```
Internify-prototype/
├─ README.md              this file
├─ internify_report.pdf   project report
├─ Internify-demo.apk     ready-to-install Android app (no setup needed)
├─ index.html  app.js  data.js  styles.css     web app (frontend)
├─ api/index.php          PHP backend (REST-style JSON API, PDO + MySQL/TiDB)
├─ vercel.json            tells Vercel to run api/index.php with the vercel-php runtime
└─ internify_app/         Flutter app (source code, tests, its own README with full setup guide)
```

## Quick start (nothing to install)
- **Web:** open the deployed Vercel URL. (`index.html` alone no longer works: the data now lives in the PHP + MySQL backend.)
- **Android:** copy `Internify-demo.apk` to a phone and install it.
- Log in with a demo account (below) or sign up as a new user.

## Running from source on a new laptop
- **Web app:** needs PHP 8.1+ with `pdo_sqlite` (see *Run locally* below). No database server is needed for local testing.
- **Flutter app:** you must install Flutter, Android Studio and the Android licences once.
  The complete Windows step-by-step guide (with troubleshooting) is in **[`internify_app/README.md`](internify_app/README.md)**.
  Short version: install Flutter 3.47+ → install Android Studio → `flutter doctor --android-licenses` →
  in `internify_app/` run `flutter pub get` then `flutter run`.

## Sharing this project with someone
Before zipping the folder, run this inside `internify_app/` (it removes about 1 GB of generated files; they are rebuilt automatically):
```
flutter clean
```
Then zip the whole `Internify-prototype` folder (keep `Internify-demo.apk` inside it).

---

## Web app details (HTML + CSS + JavaScript + PHP + MySQL)

Frontend of the Internify project (CSE 324, Integrated Design Project I): **HTML, CSS and JavaScript** talking to a **PHP backend with a MySQL database**.
`app.js` keeps a read-only snapshot (`db`) of what the signed-in user may see and calls the API for every action; `api/index.php`
owns all rules (roles, verification, approvals, notifications, ratings).

## Backend & deployment (Vercel + TiDB Cloud)
Vercel has no database and no official PHP support, so the PHP function runs on the community runtime `vercel-php` and MySQL is hosted elsewhere (TiDB Cloud Serverless, free, MySQL-compatible).

1. **Database:** create a free *Serverless* cluster at tidbcloud.com, click **Connect**, and note host, port (4000), user, password. Create a database called `internify` (or use the default `test`).
2. **Vercel → Project → Settings → Environment Variables** (Production and Preview): `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASS`, `DB_NAME`, and `APP_SECRET` (any long random string). See `.env.example`.
3. **Deploy:** push to GitHub (Vercel auto-deploys) or run `vercel deploy --prod`.
4. Open the site. The first request creates all tables and the demo data automatically.

Notes
- **Tables:** `users, jobs, applications, reviews, notifications, outbox, reports, cvs`. Passwords are bcrypt-hashed (`password_hash`). Login uses a signed HttpOnly cookie, since serverless functions have no session store.
- **CVs** are stored in the database (`cvs` table) and are limited to **4 MB** (Vercel request body limit is 4.5 MB). Only the owner, an employer who received an application from that student, or an admin can open a CV.
- **"Reset demo data"** (footer) is shown to admins only and wipes everything for all users.
- **Demo inbox:** there is still no real mail/SMS gateway. Verification and reset links are shown in the Demo inbox; logged-out visitors see only recent verification/reset links (never for admin accounts). Set `DEMO_INBOX=0` to hide that public list once real email is connected. Until then, anyone who knows a user's email can reset that user's password: fine for a demo, not for production.
- `vercel-php` is a community runtime: pin its version in `vercel.json`.

## Run locally
Install PHP 8.1+ (with `pdo_sqlite` enabled), then in this folder:
```
# Windows PowerShell
$env:DB_DRIVER="sqlite"; php -S localhost:8000
# macOS / Linux
DB_DRIVER=sqlite php -S localhost:8000
```
Open http://localhost:8000. Data is kept in a temporary SQLite file. To use MySQL instead, set `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASS`, `DB_NAME` (and `DB_SSL=0` for a local MySQL without TLS).

## Demo accounts (password `123456`)
| Role | Email |
|---|---|
| Student | student@internify.com |
| Employer | employer@internify.com |
| Admin | admin@internify.com |

The login page no longer shows demo credentials; log in with the accounts above (the admin account cannot be created via sign-up). **Change these passwords (or delete the accounts) before sharing the live URL widely.** "Reset demo data" in the admin footer restores the seed data.

## Demo inbox (simulated email / SMS)
No real mail or SMS gateway is connected. Every message the notification service would send (email verification,
password reset, application/match alerts, SMS for users who opted in) appears at **Footer → Demo inbox** (`#/outbox`).

## Suggested demo flow
1. **Home**: hero, services, category filter, How It Works.
2. **Sign up** as a student (add a mobile number for SMS) → open **Demo inbox** and click the verification link.
3. **Profile**: skills, categories, upload a PDF CV, notification settings.
4. **Dashboard**: personalised recommendations with match %. **Browse**: search + filters, best-match sort.
5. **Apply** with a cover letter → **My Applications** status tracker.
6. **Employer**: dashboard, **Post a Job** (goes to review), **Edit / Close / Reopen**, **Applicants** (view CV, Shortlist / Accept / Reject).
7. **Admin**: verify employer, approve pending post (matched students notified), handle **reported posts**, analytics, take down posts, suspend users.
8. **Student again**: 🔔 notifications + Demo inbox, status updated, ⭐ rate employer; employer public page at `#/company/<id>`.
9. **Forgot password** on the login page → reset link arrives in the Demo inbox.

## Feature status vs. report (§4)
| Feature | Status |
|---|---|
| Student / Employer registration & login, resume upload | ✅ (hashed passwords, CV stored in MySQL, viewable by the employer) |
| Email verification, forgot/reset password | ✅ (links delivered to Demo inbox) |
| Internship & job listings, category / type / location filters, search | ✅ (expired deadlines hidden automatically) |
| Personalised recommendation (rule-based) & notifications | ✅ in-app + simulated email/SMS with per-user preferences |
| Application management & status tracking | ✅ apply, withdraw, shortlist / accept / reject |
| Employer post management | ✅ create, edit (re-review), close, reopen |
| Rating & review system | ✅ after acceptance; shown on profiles and company pages |
| Security & verification | ✅ employer verification, post approval, user suspension, post reporting, email verification, role guards |
| Admin dashboard | ✅ analytics, reports, all posts, all users |
| Responsive design | ✅ |
| PHP backend, MySQL, real auth/hashing, file storage | ✅ `api/index.php` (plain PHP + PDO instead of Laravel) |
| Real email / SMS delivery | ⏳ still simulated by the Demo inbox |
| Flutter mobile app | ✅ in `internify_app/` (same features and demo data, see its README) |
| Resume builder, chat, video interview | ⏳ future scope |

Note: the Flutter app in `internify_app/` still uses its own local demo data and is not connected to this backend.
