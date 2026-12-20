# Internify — Flutter mobile app

Mobile version of the Internify web app (see the parent folder). Same screens, colours, rules and demo data.
Data is stored on the device with `shared_preferences` as a stand-in for the planned Laravel + MySQL API,
so **no server, database or internet connection is needed to run it.**

---

## 1. The easiest way: just install the APK (no setup at all)

The file `Internify-demo.apk` in the parent folder is a ready-made Android app.

1. Copy it to an Android phone (USB, Google Drive, WhatsApp…).
2. Open it on the phone and tap **Install** (allow "install from unknown sources" if Android asks).
3. Open **Internify** and log in with a demo account (see section 5).

An Android emulator works too (drag the APK onto the emulator window).

---

## 2. Run the source code on a new laptop (Windows, step by step)

You need to install a few tools once. Total download is roughly 3–5 GB. Do the steps in order.

### Step 1 — A code editor
- Install **VS Code**: https://code.visualstudio.com
- In VS Code open *Extensions* and install **Flutter** (it also installs *Dart*).

### Step 2 — Install Flutter
This project needs **Flutter 3.47 or newer (stable) with Dart 3.13.7 or newer**
(`pubspec.yaml` says `sdk: ^3.13.7`; an older Flutter will refuse to build it).

1. Download the Flutter SDK (stable) from https://docs.flutter.dev/install and unzip it to a **short path without spaces**,
   for example `C:\flutter` (not `C:\Program Files`, not a OneDrive folder).
2. Add `C:\flutter\bin` to the **PATH** environment variable
   (Start menu → "Edit the system environment variables" → *Environment Variables* → select `Path` → *Edit* → *New*).
3. Close and re-open the terminal, then check:
   ```
   flutter --version
   ```
   If it prints a Flutter version older than 3.47, run `flutter upgrade`.

### Step 3 — Install Android Studio (gives you the Android SDK and the emulator)
1. Download and install **Android Studio**: https://developer.android.com/studio (keep the default options).
2. Open it once and finish the setup wizard (it downloads the Android SDK).
3. *More Actions → SDK Manager → SDK Tools* tab → tick **Android SDK Command-line Tools (latest)** → *Apply*.
4. Accept the licences (this step is required, otherwise the Android build fails):
   ```
   flutter doctor --android-licenses
   ```
   Press `y` for every question.

### Step 4 — Check everything
```
flutter doctor
```
You need a green tick for **Flutter**, **Android toolchain** and **VS Code / Android Studio**.
(Visual Studio and Xcode warnings can be ignored — they are only for Windows-desktop / iPhone apps.)

### Step 5 — Get the project and its packages
1. Copy the project folder to the laptop (path without spaces is safest, e.g. `C:\Projects\Internify-prototype`).
2. Open a terminal **inside the `internify_app` folder** and run:
   ```
   flutter pub get
   ```
   This downloads the libraries listed in `pubspec.yaml` (needs internet, one time).
   The Poppins fonts are already included in `assets/fonts`, nothing else to download.

### Step 6 — Run the app
Pick ONE of these:

**A. On the browser (fastest, no phone/emulator needed)**
```
flutter run -d chrome
```

**B. On an Android emulator**
1. Android Studio → *More Actions → Virtual Device Manager → Create Device* → choose **Pixel 7** (or any phone),
   pick a system image (API 34 or 35, `x86_64`), *Finish*, then press ▶ to start it.
2. Wait until the phone home screen appears, then:
   ```
   flutter devices          # the emulator should be listed
   flutter run
   ```

**C. On a real Android phone**
1. On the phone: *Settings → About phone →* tap **Build number** 7 times → *Developer options* → enable **USB debugging**.
2. Connect it with a USB cable and accept the "Allow USB debugging" prompt.
3. `flutter devices` must list the phone, then `flutter run`.

The very first Android build downloads Gradle and takes **5–15 minutes**. Later runs take seconds.
While running, press `r` in the terminal for hot reload, `q` to quit.

### Build a shareable APK
```
flutter build apk --release
```
Result: `build/app/outputs/flutter-apk/app-release.apk` (about 50 MB).

### Run the tests
```
flutter analyze        # static checks, should print "No issues found!"
flutter test           # 15 tests: business rules + UI flows
```

---

## 3. Troubleshooting

| Problem | Fix |
|---|---|
| `flutter` is not recognised | PATH not set (Step 2.2) — close and re-open the terminal / VS Code. |
| "Because internify_app requires SDK version ^3.13.7 …" | Flutter is too old. Run `flutter upgrade`. |
| `Android license status unknown` / `cmdline-tools component is missing` | Do Step 3.3 and 3.4. |
| First Android build seems stuck | It is downloading Gradle (a few hundred MB). Wait. Needs internet. |
| Build fails with a Gradle / Java error | Use the Java that comes with Android Studio: `flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"` |
| Emulator is very slow / will not start | Enable virtualization (Intel VT-x / AMD-V) in BIOS and turn on Windows features *Windows Hypervisor Platform* and *Virtual Machine Platform*. |
| Phone not listed in `flutter devices` | Re-plug the cable, enable USB debugging, install the phone maker's USB driver, choose "File transfer" USB mode. |
| Strange errors after copying the project from another PC | `flutter clean` then `flutter pub get`. |
| Want the demo data back | In the app: Profile → **Reset demo data**. |

macOS / Linux work the same way (install Flutter and Android Studio, then Steps 4–6). iPhone builds need a Mac with Xcode.

---

## 4. What is inside the app

| Area | Screens |
|---|---|
| Guest | Home (hero + search, services, category filter, how it works), Browse, Login, Sign up, Forgot / reset password |
| Student | For you (match % recommendations), Browse + best-match sort, Job detail + apply, Applications (status tracker, withdraw, rate employer), Profile (skills, categories, CV, notification settings) |
| Employer | Dashboard, Post / Edit job, Close / Reopen, Applicants (shortlist / accept / reject, rate student), Company page |
| Admin | Analytics, reported posts, employer verification, post approval, all posts, user suspend |
| Common | Notifications (bell), Demo inbox (simulated email / SMS), reviews, report a post |

**How recommendations work:** score = 60% skill overlap + 25% preferred category + 15% location fit.
Jobs scoring 50% or more are shown as "Recommended for you" and trigger a notification when an admin approves a new post.

---

## 5. Demo accounts (password `123456`)

| Role | Email | What to try |
|---|---|---|
| Student | `student@internify.com` | Recommendations, apply, track applications, rate employer |
| Employer | `employer@internify.com` | Post a job, view applicants, shortlist / accept / reject |
| Admin | `admin@internify.com` | Approve posts, verify employers, handle reports, analytics |

The login screen also has one-tap buttons for these accounts.

**Suggested demo flow:** Sign up as a student → ✉ **Demo inbox** → *Open link* to verify the email → Profile (add skills + pick a PDF CV)
→ For you → open a job → Submit Application → log in as the employer → Applicants → Accept → log in as the student again → 🔔 notification → ⭐ rate employer.

---

## 6. Code structure (for developers)

Layers — each depends only on the ones above it:

```
lib/
├─ main.dart              starts the app
├─ app/                   AppContainer (creates & wires everything) + the root widget
├─ core/                  constants, formatters, AppException, theme (colours, fonts)
├─ domain/                what the app is about — no Flutter, no storage
│   ├─ entities/          AppUser, Job, JobApplication, Review, notifications ... (fromJson/toJson)
│   └─ match_calculator   the recommendation score
├─ data/                  where data lives
│   ├─ AppRepository      single source of truth (ChangeNotifier) — screens rebuild when it changes
│   ├─ LocalStorage       shared_preferences (replace with an API client for the Laravel backend)
│   └─ seed_data          demo data
├─ services/              business rules, one class per feature (Auth, Job, Application, Review,
│                         Admin, Profile, Recommendation, Notification). Rule broken -> AppException
└─ presentation/          everything you see
    ├─ shell/             app bar + bottom navigation per role, navigation helpers
    ├─ widgets/           reusable pieces (cards, pills, avatar, dialogs ...)
    └─ features/          one folder per area: auth, home, jobs, student, employer, admin, profile, notifications
test/app_test.dart        business-rule tests + UI flow tests
```

**Flow of one action** (e.g. "Apply"): button → `runAction(context, () => app.applications.apply(...))` →
`ApplicationService` checks the rules, changes the entities, calls `repo.commit()` (saves + notifies) →
screens wrapped in `Live` rebuild. A failed rule throws `AppException`, which `runAction` shows as a toast.

**Where to change things**

| I want to… | Edit |
|---|---|
| Change colours / fonts | `lib/core/theme/` |
| Add a skill, category, location | `lib/core/constants.dart` |
| Change the match formula | `lib/domain/match_calculator.dart` |
| Change a business rule | the matching file in `lib/services/` |
| Change demo data | `lib/data/seed_data.dart` (then Profile → Reset demo data) |
| Change how a screen looks | `lib/presentation/features/<area>/` |
| Connect the real Laravel API | `lib/data/` (and the services that call it). Screens and entities stay the same |

Packages used: `shared_preferences` (local storage), `file_picker` (CV selection). Nothing else.

---

## 7. Notes and limitations (prototype)
- **Demo inbox**: no real mail/SMS gateway. Email verification, password reset and every notification show up in the inbox (✉ icon).
- **CV**: the picker stores only the file name; real file storage comes with the backend.
- Passwords are stored in plain text on the device (demo only). The backend must hash them.
- All data lives on one device; there is no sync between phones.
