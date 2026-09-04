# App Review Information

Text for the **Notes** field in App Store Connect, plus the wording used to
answer the guideline 2.5.1 rejection of 26.08 (1) on 19 August 2026 (HealthKit
functionality not recognisable in the interface).

## Notes field

GymPit uses HealthKit to save a completed strength workout to Apple Health
(workout, duration, active calories, workout name, exercise summary) and to
read existing workouts, only to avoid writing the same workout twice.

Where this is identified in the app:

1. **Training tab (first screen).** An "Apple Health" card explains what GymPit
   saves and offers "Verbinden" / "Connect". It disappears once Apple Health is
   connected or the user taps "Später" / "Later".
2. **Settings ▸ Health ▸ Apple Health.** Its own section, with the connection
   status as the subtitle.
3. **Apple Health page.** Names what is written and what is read, shows the
   status, and has the buttons to grant access and to transfer earlier
   workouts. The footer explains where to revoke access in the Health app.
4. **After a workout** the summary shows an "Apple Health" row ("Gespeichert" /
   "Saved"), and every entry in the history detail shows the same row.

No account, no login. Nothing has to be set up to reach any of these screens.

## Screen recording

Apple asks for a recording made on a physical device. Record with Apple Health
still unconnected — the card on the training screen is only there until the
permission is granted (resetting it: iOS Settings ▸ Health ▸ Data Access &
Devices ▸ GymPit ▸ turn everything off).

1. Launch the app: the "Apple Health" card sits on the training screen.
2. Tap "Connect": the HealthKit permission sheet appears; grant access.
3. Settings ▸ Health ▸ Apple Health: the page with what is written, what is
   read, and the connection status.
4. Finish a workout: the summary shows "Apple Health · Saved".
5. History ▸ that workout: the same row.

## Reply to the rejection

Thank you for the review. Apple Health is now identified in the app itself:
a card on the first screen of the Training tab names the integration and what
GymPit writes, Settings has a separate "Apple Health" section with the
connection status and a page describing what is written and what is read, and
every saved workout shows its Apple Health state in the summary and in the
history detail. A screen recording made on an iPad is attached and the same
description is in the App Review Information notes.
