# Stick device testing

Fill in one cell per device: `pass`, `fail` or a short note. Leave a cell blank
until it was tested. Test on an Android 16 emulator, an Android 8 (API 26)
emulator and a real phone over USB (`flutter run --release -d <id>`).

## Checklist

| # | Check | Android 16 emulator | Android 8 emulator | Real phone |
|---|---|---|---|---|
| 1 | Setup takes under 30 s | | | |
| 2 | Notification permission prompt appears (Android 13+ only) | | | |
| 3 | Check-in updates the screen instantly | | | |
| 4 | Move the device date +2 days: Home turns grey "paused", "Pick it back up" gives the rescue screen | | | |
| 5 | Day 3 rescue ("Day 3. This is where most people quit. Not you.") | | | |
| 6 | Learned quit day shows on attempt 2 | | | |
| 7 | Voice and video record, 15 s cap stops on its own | | | |
| 8 | Deny the microphone/camera permission: record screen explains why and offers "Open settings"; the prompt does not appear twice | | | |
| 9 | Deny, then allow in system settings, come back: recording works | | | |
| 10 | Permission deny flow on Android 13+: deny notifications in setup, setup still finishes and the app works | | | |
| 11 | Replay: tap gate, skip, "See all" | | | |
| 12 | Voice (.m4a) clip replays and plays sound | | | |
| 13 | Video clip records and replays | | | |
| 14 | Camera is released when the app goes to the background while recording (camera indicator off, no crash) | | | |
| 15 | Reminder arrives at the set time | | | |
| 16 | Scheduled reminder survives a reboot (release build) | | | |
| 17 | Tapping a "paused" reminder opens the replay (cold start and app open) | | | |
| 18 | Edge-to-edge: no content hidden under the status or navigation bar | | | |
| 19 | Predictive back gesture on Android 16 | | | |
| 20 | Setup: system back on every step goes to the previous step; on the welcome screen it leaves the app | | | |
| 21 | Progress numbers match what happened | | | |
| 22 | Fresh start, with and without keeping clips | | | |
| 23 | Battery tip shows for the real phone brand (Xiaomi, Samsung, Oppo, Vivo, Realme) | | | |
| 24 | App works in airplane mode | | | |

## 1.1 onboarding

**Uninstall any 1.0 build first.** 1.1 changed the database without an upgrade step, so installing over 1.0 fails to open.

| # | Check | Android 16 emulator | Android 8 emulator | Real phone |
|---|---|---|---|---|
| 25 | Fresh install: welcome → quiz → pick a template → why → reminder → wall → promise, in under 60 s | | | |
| 26 | Quiz Continue stays grey until an answer is picked; Skip works on both questions | | | |
| 27 | Template sheet: name and tiny version prefilled and editable; "My own habit" needs a name | | | |
| 28 | Back arrow and back gesture keep earlier answers (typed reason, picked habit) | | | |
| 29 | Reminder wheel and Morning / Lunch / Evening chips set the time; first reminder arrives at it | | | |
| 30 | Deny notifications at the reminder step: setup still finishes | | | |
| 31 | "I promise. Record it" opens recording, then Home; "Skip recording" goes straight Home | | | |
| 32 | Day 3 rescue shows the quiz hint (e.g. "Too tired? The tiny version is enough today.") | | | |
| 33 | System font at largest size: every onboarding screen scrolls, the big button stays visible | | | |

## 1.1 home, tabs, timer, intro

| # | Check | Android 16 emulator | Android 8 emulator | Real phone |
|---|---|---|---|---|
| 34 | Cold start plays the logo intro (dot drops, STICK slides in, ~0.8 s); a tap skips it; returning to the open app does not replay it | | | |
| 35 | "Remove animations" on (Accessibility): no intro, no sparks, number changes at once | | | |
| 36 | Week strip: today dashed, checked days lime; a missed day looks like a future day | | | |
| 37 | Slide: ticks at ¼ ½ ¾, a firm tap at lock, track fills lime; letting go early springs back with no buzz | | | |
| 38 | Check-in moment: number rolls up (Road style glides), today's circle pops, sparks, light tap | | | |
| 39 | Day 3 → 4: two strong taps, then the Day 4 screen | | | |
| 40 | Settings → Check-in Tap: Home shows the Done today button | | | |
| 41 | TalkBack: the slide is announced as "Done today" and a double-tap checks in | | | |
| 42 | Tabs: Home / Progress / Messages / Settings; back gesture on another tab goes to Home; on Home it leaves | | | |
| 43 | Messages tab: list, "+ Add a message", "▶ Play" | | | |
| 44 | First Home visit: slide tip, then Messages tip; never again after OK | | | |
| 45 | Rescue: "⏱ 2-min timer" and long-press on the slide open the timer; Pause/Resume; reaching 0 or Done checks the day in | | | |
| 46 | Quiz "Day 2" (or "a week or two"): wall screen and promise say day 2 (7), rescue shows that day, Progress says "Get past Day 2 (7)" | | | |
| 47 | Short phone (Android 8 emulator, small screen) in rescue: the slide bar is reachable (scroll if needed) | | | |

## 1.2 Pro, widgets, wall

Purchase rows need the internal build with license testers (`pro_unlocked=false`). The rest run on a debug build with `--dart-define=ALL_PRO=true`.

| # | Check | Android 16 emulator | Android 8 emulator | Real phone |
|---|---|---|---|---|
| 48 | Purchase each plan (monthly, yearly with the 7-day trial, lifetime): Pro unlocks at once (internal build, license tester) | | | |
| 49 | Restore after uninstall and reinstall: Pro comes back without buying again | | | |
| 50 | Offline for 3 days, then 8 days: Pro stays on for the grace period, then asks to reconnect | | | |
| 51 | Cancel in Google Play, then wait for expiry: Pro ends only at the end of the paid time | | | |
| 52 | Refund a purchase: Pro is removed; all habits stay, one usable, the rest read-only | | | |
| 53 | Pending UPI payment: app shows pending, Pro unlocks only after it completes | | | |
| 54 | Upgrade from 1.1.1 with data: habits, clips and check-ins intact, nothing locked wrongly | | | |
| 55 | Upgrade from 1.1.1 with a habit past 14 check-ins: the day-14 card is not offered again (pre-marked as shown) | | | |
| 56 | Widgets without Pro: each of the five designs (Compact 2x1, Big number 2x2, Week 4x1, Milestone 2x2, Card 4x2) shows the locked state | | | |
| 57 | Widgets with Pro: not done today is dark, done is lime, for all five designs | | | |
| 58 | Widget growth: resize each design and check the tiers (daily line, then week circles, then milestone bar), one row per stage, no clipping | | | |
| 59 | Widget "Which habit?" picker: styled, lists every habit, the choice sticks after a reboot | | | |
| 60 | Widget after 3 am: yesterday's lime turns dark for the new day without opening the app | | | |
| 61 | Android 8 widget path: sizing below API 31 (no responsive layouts) still picks the right layout for each design | | | |
| 62 | Two habits with reminders: each reminder arrives at its own time with its own habit name | | | |
| 63 | Daily reminder line: a normal reminder has the new line, day 3 has none | | | |
| 64 | Day-14 share card: shows on day 14, Share opens the Android share sheet, Save image uses the system file picker (no storage permission), caption is copied to the clipboard | | | |
| 65 | "Past your wall" on quit day + 1: once for a quit day of 7 and once for the fallback 3, and again after a fresh start | | | |
| 66 | Heat map with misses: showed-up days lime, missed days dark grey, scrolls and reads correctly | | | |

## Release bundle permission check

Build `flutter build appbundle --release`, then inspect the AAB (or an APK made
from it):

```
~/Library/Android/sdk/cmdline-tools/latest/bin/apkanalyzer manifest permissions build/app/outputs/bundle/release/app-release.aab
```

| Check | Result |
|---|---|
| Network-related entries are exactly `INTERNET` (PostHog analytics), `ACCESS_NETWORK_STATE` and `com.android.vending.BILLING`, nothing more | |
| No `SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM` | |
| No `READ_EXTERNAL_STORAGE` or `WRITE_EXTERNAL_STORAGE` | |
| Release is signed with the upload key (not the debug key) | |
