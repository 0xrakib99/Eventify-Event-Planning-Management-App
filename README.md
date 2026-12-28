# Eventify — Event Planning & Management App

Offline-first Flutter app (GetX + Hive). No Firebase / no server setup needed:
local account, events, guests & RSVP, budget & expenses, tasks, calendar,
invitations, vendors, reminders, reports (PDF/CSV), Bangla + English,
Light/Dark theme, currency choice.

- App ID: `com.rakib.eventify`
- Version: 1.0.0+14
- Primary color: #6C3CE9, background #F7F6FB

## Run
Open this folder in Android Studio and run, or:
```
flutter pub get
flutter run
```

## Fresh clone note (icons)
Launcher icon PNGs do not travel with the GitHub snapshot push. After a
fresh clone, regenerate them once before building:
```
python tool/generate_icons.py
```
(requires Pillow: `pip install pillow`)

- v2: guest gift money — add money per guest, auto total on Guests, event, dashboard and reports.

- v3: guest gift item (e.g. Glass) — money total + item list on Guests, event, dashboard and reports/PDF/CSV.

- v4: tap guest name in list/event to open Guest Details (name, age, blood group, contact, gift money/item, edit/delete/check-in). Age/blood group/contact are optional in the guest form.

- v8: language switch (English/বাংলা) at the top-right of the login page, premium login design.

- v14: authentication bypassed — splash goes straight to Home, no
  login/sign up screen and no Logout button. Auth code is kept in the
  repo for later; existing account data stays visible, fresh installs
  use a local guest user.
