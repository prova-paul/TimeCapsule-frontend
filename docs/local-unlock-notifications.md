# Local unlock notifications (plan)

Status: **built** (ADR-0018). The tap now opens Home and plays the unlock animation, not the Notifications page.

## What the user gets

When a Capsule unlocks, the phone shows a notification:

> 🎉 Your capsule "Our first trip" is now unlocked

Tapping it opens the app on the **Notifications** page, the same page the bell opens.

Android and iOS only. The web app keeps the in-app bell as it is.

## The idea in one line

The app already knows each locked Capsule's unlock moment (`unlockAt` on Timeline items),
so the **phone schedules its own alarm-style notification** for that moment.
No server change, no Firebase, no Apple paid account.

## How it works

1. **The app opens or comes back to the front.**
2. It fetches the user's **sealed** and **upcoming** Capsules.
3. It **clears** the old scheduled alerts and **schedules** one per Capsule at its `unlockAt`.
   Clearing first keeps it correct when a Capsule was deleted or the list changed.
4. At unlock time the **phone's system** shows the alert, even if the app is closed.
5. **Tap:** the app opens `/notifications`.
   - App open or in the background: it goes to the page straight away.
   - App was closed: at startup it sees it was launched by the notification and opens the page.
6. **Log out** clears all scheduled alerts, so the next person on the phone doesn't see them.

```
App opens ──► fetch locked Capsules ──► clear + schedule alerts
                                              │
                         (app can be closed now)
                                              ▼
Unlock time ──► phone shows alert ──► tap ──► app opens Notifications page
```

## What to build

| Part | Change |
|---|---|
| Packages | `flutter_local_notifications` (shows alerts), `timezone` (schedules at a time) |
| Core | A small `UnlockAlerts` service: `replaceAll(capsules)`, `clear()`; does nothing on web |
| App shell | Call it on app start and on resume (next to the existing refresh-on-resume) |
| Router | Tap → `go('/notifications')`; cold start → open there first |
| Session | `logout()` also calls `clear()` |
| Permission | Ask once after login (Android 13+ and iOS require it) |
| Android | `POST_NOTIFICATIONS` and boot-receiver entries in `AndroidManifest.xml`; desugaring in `build.gradle` |
| iOS | A few lines in `AppDelegate.swift` so alerts show and taps reach Flutter |
| ADR | A new ADR: ADR-0001 says notifications are in-app only; this adds phone alerts |
| Tests | Which Capsules get an alert (future `unlockAt` only, soonest first, max 40); tap goes to `/notifications`; logout clears |

## Does it work when the app is closed?

**Yes**, once the alert is scheduled. The catch: the app must be **opened once after the Capsule is sealed**.

| Situation | Works? |
|---|---|
| You sealed a Capsule, then closed the app | ✅ |
| Phone locked, or app swiped away | ✅ |
| Phone restarted | ✅ (Android needs the boot receiver; iOS keeps alerts itself) |
| Someone sealed a Capsule **for you** and you haven't opened the app since | ❌ The phone doesn't know about it yet |
| App reinstalled | ❌ Until it is opened once |
| Realme / Xiaomi / Oppo with strong battery saving | ⚠️ Can be late or blocked unless battery optimisation is off for the app |

## Limits

- **Android timing:** alerts may come a few minutes late (battery saving).
  On-the-second timing needs the extra "exact alarm" permission. Not worth it for this app.
- **iOS cap:** at most 64 scheduled alerts per app, so we schedule only the **soonest 40**.
- **Capsules sealed for you** only get an alert after you next open the app.

## Later: FCM push

To cover every case, including a Capsule sealed for you while the app is never opened,
add **FCM push**: the server sends the alert at unlock time.
It needs backend work (device tokens, a sender) and, for iOS, an Apple Developer account ($99/yr).

**Best setup: local alerts now (free, phone-only), FCM later.**

## Cost and effort

- Money: **free**.
- Work: about **one day**, including tests and the ADR.
- Test on a **real Realme phone** with battery saving on: it's the most likely place to fail.
