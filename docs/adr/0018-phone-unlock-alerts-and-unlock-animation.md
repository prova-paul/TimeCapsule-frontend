# Phone alerts at the Unlock Moment, and an unlock animation on Home

The owner asked for a phone notification when a Capsule unlocks, and for that tap to lead to a capsule-unlocking animation, then a choice to open it now or later (3 Dec 2026). ADR-0001 kept notifications in-app only.

Decided:
- **Phone alerts are local**: the Android and iOS apps schedule them with `flutter_local_notifications` at each locked Capsule's `unlockAt`; the phone shows them even when the app is closed. No server, Firebase or Apple account. The web keeps the in-app bell only.
- **When they are scheduled**: on app start, resume and hide, the app fetches the soonest 20 Upcoming and 20 Sealed Capsules, clears the old alerts and schedules one per future Unlock Moment (at most 40; iOS holds 64). Log out clears them.
- **Tap** opens Home (`/timeline?unlocked=<id>`), which plays the unlock animation for that Capsule, then asks "Your capsule is ready! Would you like to open it?" — **Yes, Open Capsule** opens it (and records the first open, as before); **Maybe Later** leaves it unopened, and its card says **Ready to open**.
- **Ready to open** comes from the server: Timeline items carry `readyToOpen` (unlocked, I am the Recipient, `first_opened_at` is empty) and `sealedAt` ("Sealed on …" in the animation). An Owner who sent a Capsule to someone else never gets the animation: only Recipients open Capsules.
- **Once per Capsule per device**: without a tapped alert, Home plays it for the newest unopened Capsule it has not played yet; played ids are kept on the device. Reduced motion shows the opened envelope and the question at once; a tap skips ahead.

Accepted limits: an alert is scheduled only after the app has run once since sealing (a Capsule sealed *for* someone reaches their phone when they next open the app); Android may deliver it a few minutes late (inexact alarms, no extra permission); heavy battery savers (Realme, Xiaomi) may delay it.

Rejected for now: FCM push (needs backend tokens and, for iOS, the paid Apple account; it remains the way to reach a phone that never opens the app); exact alarms (an extra Android permission for minutes of accuracy).
