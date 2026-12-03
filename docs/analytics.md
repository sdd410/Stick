# Using PostHog for Stick

Stick sends anonymous usage events to PostHog EU (`https://eu.i.posthog.com`). Never write a real project key into any file in this repo.

## Setup

1. Create a free PostHog account on the **EU** cloud (`eu.posthog.com`), then create a project called **Stick**.
2. In PostHog project settings, turn on **Discard client IP data**.
3. Copy the project API key (`phc_...`) into the GitHub repository secret `POSTHOG_KEY` (see `docs/RELEASING.md`).
4. For a local test run, pass the key with `--dart-define`:
   ```
   ~/development/flutter/bin/flutter run --dart-define=POSTHOG_KEY=phc_...
   ```
   Running without `POSTHOG_KEY` uses `NoopAnalytics` and sends nothing.
5. Watch events arrive under **Activity → Live events**.

Free tier: 1M events a month. Stick sends a handful of events per user per day.

Session replay is off. Stick sends events only.

## Dashboard insights

Build these insights in PostHog and pin them to a **Stick** dashboard:

- **Onboarding funnel:** `Application Installed` → `onboarding_step` (each step) → `habit_created`.
- **The wall funnel:** `checked_in` where `day` = 1 → 3 → 4 → 7 → 14.
- **Retention:** `habit_created` → `checked_in`, daily, 14 days.
- **After a miss:** `rescue_action` broken down by `action`.
- **Pro:** `paywall_viewed` → `purchase` (`result = success`), broken down by `plan`.
- **Trends:** `clip_recorded`, `timer_used`, `replay_played` and `share_card_shared` per week. (Installed widgets are recorded on the `widget_kinds` super property.)

## Super properties

Every event includes these super properties (refreshed on app open and changes):

- `app_version`: app version string (for example `1.2.0`)
- `is_pro`: bool (`true` or `false`)
- `habit_count`: integer count of active (non-archived) habits
- `home_style`: `bigNumber` or `road`
- `check_in_mode`: `slide` or `tap`
- `widget_kinds`: sorted list of installed widget kinds (`compact`, `big`, `week`, `milestone`, `card`)

## Events

All events and property builders live in `lib/domain/analytics_events.dart`. Lifecycle events (`Application Installed`, `Application Opened`) are also enabled.

| Event | Properties |
|---|---|
| `onboarding_step` | `step` (`welcome`, `quitDay`, `reason`, `habit`, `why`, `reminder`, `wall`, `promise`), `short_flow` (bool) |
| `habit_created` | `template` (built-in template ID or `custom`), `quiz_quit_day` (optional: `day1`, `day2`, `day3`, `weekOrTwo`, `notSure`), `quiz_reason` (optional: `tired`, `busy`, `bored`, `missedOne`, `notSure`), `reminder_hour` (int, 0 to 23), `short_flow` (bool) |
| `notification_permission` | `granted` (bool) |
| `checked_in` | `day` (int, Day N), `attempt` (int) |
| `quit_day_learned` | `quit_day` (int) |
| `wall_passed` | `quit_day` (int) |
| `day_14_reached` | `attempt` (int) |
| `rescue_shown` | `reason` (`quitDay`, `paused`, `afterMiss`), `day` (int), `attempt` (int) |
| `rescue_action` | `action` (`checkIn`, `pickBackUp`, `reset`), `day` (int) |
| `fresh_start` | `keep_clips` (bool), `day_reached` (int) |
| `clip_recorded` | `type` (`voice`, `video`), `duration_s` (int, rounded seconds) |
| `replay_played` | `source` (`notification`, `home`, `weekly`, `list`) |
| `timer_used` | `completed` (bool) |
| `share_card_shared` | `kind` (`day14`, `test`) |
| `paywall_viewed` | `from` (`multipleHabits`, `homeWidget`, `history`, or `settings`) |
| `purchase` | `plan` (`monthly`, `yearly`, `lifetime`), `result` (`success`, `cancelled`, `error`) |
| `setting_changed` | `setting` (`homeStyle`, `checkInMode`, `reminderTime`, `shareUsage`), `value` (enum name, bool, or int) |

Weekly replay opened from Home is logged with `source: home`.

## Handling a deletion request

Users can request deletion from **Settings → Delete my usage data**, which opens an email containing their anonymous PostHog ID (`<ID>`). After the email app opens, Stick clears the stored ID and starts a new anonymous ID so the deleted ID is never reused.

You will need a PostHog personal API key with **person write** scope (`<PERSONAL_API_KEY>`), your project ID (`<PROJECT_ID>`), and the project key (`<PROJECT_KEY>`). Never commit a personal API key or real project key into the repo—always keep placeholders only.

1. **Create a person profile and link past anonymous events** by sending a `$set` capture event:
   ```bash
   curl -X POST https://eu.i.posthog.com/i/v0/e/ \
     -H 'Content-Type: application/json' \
     -d '{"api_key":"<PROJECT_KEY>","event":"$set","distinct_id":"<ID>","properties":{"$set":{"deletion_requested":true}}}'
   ```
   This creates a person profile for `<ID>` and links the earlier anonymous events to it.
2. **Check the person exists** via the persons API:
   ```bash
   curl -H 'Authorization: Bearer <PERSONAL_API_KEY>' \
     'https://eu.posthog.com/api/projects/<PROJECT_ID>/persons/?distinct_id=<ID>'
   ```
   If `results` is empty, wait a minute for ingestion to finish and retry.
3. **Bulk delete the person and their events:**
   ```bash
   curl -X POST \
     -H 'Authorization: Bearer <PERSONAL_API_KEY>' \
     -H 'Content-Type: application/json' \
     'https://eu.posthog.com/api/projects/<PROJECT_ID>/persons/bulk_delete/' \
     -d '{"distinct_ids":["<ID>"],"delete_events":true}'
   ```
   Deletion is asynchronous in PostHog.
4. **Reply to the user's email** confirming deletion (the promise is deletion within 30 days).
