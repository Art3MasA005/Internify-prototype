# Internify — Internship & Job Platform (CSE 324 project)

Internify connects **students** with internships and jobs. Students get personalised recommendations based on their skills,
**employers** post openings and manage applicants, and an **admin** verifies employers and approves posts.
Full project description: `internify_report.pdf`.

This folder contains two ready-to-run prototypes with the same features and demo data:

| What | Where | Technology | How to run |
|---|---|---|---|
| **Web app** | this folder (`index.html`, `app.js`, `data.js`, `styles.css`) | HTML, CSS, JavaScript | double-click `index.html` |
| **Android app** | `internify_app/` | Flutter (Dart) | install `Internify-demo.apk`, or see `internify_app/README.md` |

```
Internify-prototype/
├─ README.md              this file
├─ internify_report.pdf   project report
├─ Internify-demo.apk     ready-to-install Android app (no setup needed)
├─ index.html  app.js  data.js  styles.css     web app
└─ internify_app/         Flutter app (source code, tests, its own README with full setup guide)
```

## Quick start (nothing to install)
- **Web:** open `index.html` in Chrome or Edge. That's it — no server, no internet needed.
- **Android:** copy `Internify-demo.apk` to a phone and install it.
- Log in with a demo account (below) or sign up as a new user.

## Running from source on a new laptop
- **Web app:** only a browser is needed. (Optional local server: install Node.js, then run `npx serve .` in this folder.)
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

## Web app details (HTML + CSS + JavaScript)

Frontend of the Internify project (CSE 324, Integrated Design Project I), built with **HTML, CSS and JavaScript** as in the report.
Data is kept in the browser (`localStorage` for records, `IndexedDB` for uploaded CVs) as a stand-in for the planned **Laravel + MySQL** backend.
The data layer (`db`, `save()`, `notify()`, helpers in `app.js`) is the part that gets replaced by API calls.

## Run
Double-click `index.html` (Chrome/Edge), or serve the folder:
```
npx serve .
```

## Demo accounts (password `123456`)
| Role | Email |
|---|---|
| Student | student@internify.com |
| Employer | employer@internify.com |
| Admin | admin@internify.com |

The login page no longer shows demo credentials; log in with the accounts above (the admin account cannot be created via sign-up). "Reset demo data" in the footer restores the seed data.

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
| Student / Employer registration & login, resume upload | ✅ (CV stored in IndexedDB, viewable by employer) |
| Email verification, forgot/reset password | ✅ (links delivered to Demo inbox) |
| Internship & job listings, category / type / location filters, search | ✅ (expired deadlines hidden automatically) |
| Personalised recommendation (rule-based) & notifications | ✅ in-app + simulated email/SMS with per-user preferences |
| Application management & status tracking | ✅ apply, withdraw, shortlist / accept / reject |
| Employer post management | ✅ create, edit (re-review), close, reopen |
| Rating & review system | ✅ after acceptance; shown on profiles and company pages |
| Security & verification | ✅ employer verification, post approval, user suspension, post reporting, email verification, role guards |
| Admin dashboard | ✅ analytics, reports, all posts, all users |
| Responsive design | ✅ |
| Laravel backend, MySQL, real auth/hashing, file storage, real mail/SMS | ⏳ backend phase (needs PHP + Composer, not set up here) |
| Flutter mobile app | ✅ in `internify_app/` (same features and demo data, see its README) |
| Resume builder, chat, video interview | ⏳ future scope |

Note: passwords are stored in plain text in `localStorage` because this is a demo with no server. The Laravel version must hash them.
