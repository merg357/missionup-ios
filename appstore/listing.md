# MissionUp — App Store Connect listing pack (PREPARED, not submitted)

Copy mirrors the Google Play listing record for the same app (source:
`/home/hatch/workspace/google-play-apps/missionup/release/v1.0/listing/listing-text.md`,
full description as expanded 2026-12-18, 3,930 chars on Play), with store
wording adapted for the App Store and the alarm description rewritten
honestly for iOS (see the alarm note in BUILD-RECORD-IOS.md: iOS delivers
a notification alert — no full-screen takeover, no Doze, no looping
sound). Pricing parity verified 2026-12-18 from BUILD-RECORD.md: $0.99
PAID-UPFRONT, NO in-app products, NO pro_unlock (unlocked AAB, all
missions included).

## Identity
- **Name:** `MissionUp` (9 — exact Play title parity)
- **Subtitle:** `Mission alarm clock` (20)
- **Bundle ID:** com.mergifystudios.missionup
- **SKU:** missionup-ios
- **Categories:** Productivity (primary) — Play: Productivity
- **Price:** $0.99 paid-upfront (tier 0.99). No IAP, no subscriptions, no ads.
- **Age rating:** expected 4+ (questionnaire at submission; no objectionable content).

## Promotional text (170 chars)
The alarm you have to earn your way out of. MissionUp alerts you — and the mission is the only way to dismiss it. Math, typing, memory and chained missions, all included.

## Description
The alarm you have to earn your way out of.

MissionUp is a mission alarm clock for heavy sleepers. When it alerts, the mission is the only way out — finish a short mission and the alert clears. There is no snooze button to hide behind, and a wrong answer never dismisses anything: the alarm ends when the mission is done, and not a tap sooner. If you can sleep through anything, set alarms you switch off half-awake, or need your brain awake before your feet hit the floor, this is the alarm clock built for you.

MISSIONS — ALL INCLUDED
You pay once on the App Store and the whole mission set is yours:
• Math — solve 3 problems (addition, subtraction, multiplication) to stop the alarm
• Typing — type the shown phrase exactly, letter for letter
• Memory — watch the sequence, then repeat it from memory
• Chained — math then typing, back to back

Every mission can be practiced from the Alarms screen before you trust it with a real morning, so the first time you meet a mission at 5 a.m. is not the first time you've seen it. Pick a different mission per alarm: math for the weekday wake-up, chained for the early shift you absolutely cannot miss.

Unlimited alarms. No subscription. No ads. No account. No in-app purchases.

WHY A MISSION WORKS
A snooze button asks a sleeping brain for a decision, and the sleeping brain always votes for more sleep. A mission skips the vote: solving a problem, typing a phrase exactly, or holding a sequence in memory takes just enough real thought that, by the time the alert clears, you are actually awake — not bargaining with an alarm from inside a dream.

WHO IT'S FOR
Heavy sleepers. Shift workers facing a 4 a.m. report time. Students with an early exam and a history of sleeping through the gentle kind of alarm. Anyone whose phone's built-in alarm has become a suggestion. MissionUp is deliberately not a sleep tracker, a gentle-wake sunrise simulator or a radio app — it does one job, until you're up.

ONE-TIME OR REPEATING — YOUR WEEK, COVERED
Set a one-time alarm for tomorrow's early start, or repeating alarms for your regular schedule. A one-time alarm is spent when you dismiss it; a repeating alarm re-arms itself for its next occurrence the moment you finish the mission. Change your mind and alarms are easy to edit, disable or delete — an alarm only ever alerts when it's switched on.

BUILT TO ACTUALLY ALERT — AND HONEST ABOUT iOS
Mission alarms live or die on reliability, so MissionUp is engineered around the failure this category is known for — alarms that never alert:
• A notification alert scheduled for the exact time you set, with sound
• Tapping the alert opens the dismissal mission directly
• Enabled alarms stay scheduled across restarts — pending notifications persist on their own
• The mission is the only way to dismiss: a wrong answer never clears the alert
• If notifications aren't allowed yet, the app asks iOS for permission and routes you to the right settings screen
Honest limit: iOS has no full-screen alarm takeover — the alert is one notification, it does not loop sound until dismissal, and it cannot bypass Silent mode or a Focus. Keep notifications allowed and sound on, and do not force-quit MissionUp, or no alarm app can alert you.

A MORNING WITH MISSIONUP
The alert arrives on time, with sound. You tap it and the mission opens. Half-asleep tapping does nothing — the mission is the only way out. Three math problems later your brain is genuinely awake, the alert clears, and the day starts when you said it would. Tomorrow's repeating alarm is already armed; tonight you change nothing.

PRIVATE BY DESIGN
MissionUp collects nothing. It contains no network code at all. Your alarms live only on this phone.

PERMISSIONS, IN PLAIN WORDS
• Notifications — so the alarm can alert you at the time you set, with sound.

Made by Mergify Studios.

## Keywords (100 chars)
alarm clock,mission alarm,heavy sleeper,wake up,math alarm,no snooze,shift work,morning

## URLs
- **Privacy Policy URL:** https://mergifystudios.com/missionup/privacy.html
- **Support URL:** https://mergifystudios.com/ (fleet site; app page where published)

## App Privacy label
Data Not Collected — verified from the core: no network code at all
(the Android build holds no INTERNET permission), alarms and counts in
on-device storage only (localStorage + an on-device UserDefaults mirror
for reboot restore), no accounts, no analytics, no tracking. Declare
"Data Not Collected" at submission.

## App Review Information
- **Sign-in required:** No.
- **Notes:** Paid-upfront app, no in-app purchases. Alarms are local
  notifications: set an alarm a few minutes ahead, lock the phone, and
  tap the alert when it arrives — the dismissal mission opens and only
  completing it dismisses the alarm. See BUILD-RECORD-IOS.md for the
  bridge surface, the iOS cuts, and the honest iOS alarm-capability note.
