# Changelog

All notable changes to GymPit are documented in this file.

## [27.01] - 2027-01-01

### Added

- **An overview of all workouts.** The history has a new first tab that adds up
  workouts, time, volume, calories, sets and repetitions across every exercise
  and routine. Tapping a figure shows it as a bar chart; tapping a bar shows
  its value. The period is 30 days, 90 days, one year or everything, with the
  average per workout and the change from the period before.
- **The summary after a workout compares with the last time.** It names the
  difference in volume, time, sets and calories to the previous workout of the
  same routine.

### Changed

- **The summary after a workout is one page.** It used to be three pages to
  swipe through, with the new records on the last one. Volume is now at the
  top, followed by the records and all exercises.
- **The training screen starts with the start button.** Before a workout it
  shows the expected duration and the last workout instead of counters that are
  always 0 at that point. The duration is the average of the last five workouts
  of the routine.
- The history tiles sit directly on the page, and their values are no longer
  yellow or green text on white. A small trophy marks an exercise whose latest
  weight is also its highest.
- An exercise done for the first time no longer counts as a record.
- "Graphs" is now called "Charts", and the exercise details use the same
  background as the rest of the app.

### Fixed

- **Logging a set no longer stalls.** Once the history had been opened, its
  charts kept running in the background: every logged set redrew all of them,
  and each one searched the whole history many times. The values are now worked
  out once and kept until the history changes.
- Dates follow the language chosen in the app. They mixed two languages, as in
  "1. Jan 2027 at 18:31".

## [26.09] - 2026-09-04

### Added

- **Apple Health is visible in the app.** A card on the training screen names
  the integration and says what GymPit writes; the settings have their own
  "Apple Health" entry with the connection status, and a page that spells out
  what is written (workout, duration, active calories, name, exercise
  summary) and what is read (existing workouts, only to avoid duplicates).
  Every stored workout shows its Apple Health state in the summary and in the
  history detail. App Review rejected the first submission under guideline
  2.5.1 because the HealthKit use was not recognisable in the interface.
- **The muscle distribution can be read two ways.** Settings ▸ Training ▸
  Muscle distribution switches between the share each group has in the planned
  workout and how much of each group is already done. Groups at 0 % are left
  out, and a switch under the selector brings them back.
- **A third reading of the muscle distribution: exercises.** Settings ▸
  Training ▸ Muscle distribution now also counts whole exercises instead of
  sets. Every exercise counts once, for the group it works the most, so two leg
  exercises next to one chest exercise read as 66.7 % legs and 33.3 % chest,
  with no other group in the list.
- **The exercise picker separates machines from free exercises.** A selector
  above the catalogue switches between all entries, machines only, and free
  exercises only. Both kinds used to sit in one list per muscle group, machines
  first, which made the free exercises easy to miss when a routine was put
  together.
- **How HealthPit is installed is explained in the app.** Settings ▸ Data /
  Interfaces ▸ Home Assistant says that HealthPit is a custom integration
  installed through HACS and links to its repository. The hint disappears once
  HealthPit is connected.
- **38 Pilates and yoga exercises**, each with a MET value so calories can be
  worked out from body weight and duration.
- **GymPit speaks HealthPit's identifiers.** A set now travels as
  `WRK_SET_WEIGHT`, `WRK_SET_REPS`, `WRK_SET_VOLUME`, `WRK_SET_RPE` instead of
  GymPit's own field names. The translation table in the middle — which both
  sides had to maintain — is gone. The identifiers come from a generated file
  (`HealthPitMetricIDs.swift`); renaming one in HealthPit breaks this build
  instead of letting the two apps drift apart quietly.
- Manually created exercises travel as `custom-<uuid>` with their plain name,
  so they arrive as their own value rather than being dropped.
- Set types are sent as language-neutral codes (`WORKING`, `WARMUP`,
  `DROPSET`, `FAILURE`). The German words would change with a translation and
  are useless as identifiers.

- **The sport travels as an identifier.** A session now carries
  `sport_type: "STRENGTH_TRAINING"` beside its name. Without it HealthPit had
  to read the name back into a sport — which works while it is called
  "strength_training", but it is guessing, and guessing has already made three
  sports out of one there.
- **The past reaches Home Assistant.** After every sync GymPit asks HealthPit
  to backfill the statistics of the uploaded sessions. Home Assistant cannot
  backdate the state of a sensor, only its statistics — without that call a
  chart over a year showed a single session, the last one.
- Saved workouts can be edited. Open an entry in the history and tap Edit to
  correct its date, duration, calories, note, exercises, sets, weights, and RPE.
  The corrected workout replaces the previous one in Apple Health and HealthPit
  instead of being written a second time.
- The exercise overview has an Edit button that jumps straight into the
  exercise and device editor, so a machine's settings can be changed from the
  screen that opens when an exercise is tapped during a workout.

### Changed

- **Less work per redraw on the training screen.** A set row compared itself
  against four values that were recalculated from the whole history on every
  redraw; they are now worked out once per exercise and kept until the history
  changes. The history is also sorted once instead of once per exercise. The
  three themed surface colours are built once as well — they came from a
  dynamic `UIColor`, which hands back a new instance on every access, so a
  background never compared equal to the one already on screen.
- **Fewer calls out of the app after every change.** The Live Activity is kept
  as a reference instead of asking ActivityKit for the running activities after
  every change of the plan, and the watch only receives a state it does not
  already have.
- **Exercise pictures are trimmed on a small copy.** The border was found by
  scanning all 518 400 pixels of the full image on the main thread, up to four
  times over, the first time a picture appeared.
- Apple Health moved out of "Daten / Schnittstellen" into its own settings
  section; the old entry keeps a link to it and now lists only Home Assistant
  and CSV.
- The open exercise list during a workout is called "More open" and no longer
  counts the exercise that is already on display above it. It read 15/15 while
  one of the fifteen was open at the top of the screen.
- **Equipment presets removed from the catalogue.** Seat, backrest, handle and
  range start empty. Before, adding an exercise copied a preset from the
  catalogue, and that number travelled to Home Assistant as if the user had
  set it — a sensor that always said "4". Only what is actually entered is
  sent now.

- The weight step of an exercise is now typed in as a number instead of being
  picked from a preset list. Steps a gym actually has, such as 1.75 kg, can be
  entered directly. The value is still stored in kilograms and shown in the
  selected unit.

- The Apple Health and local network permission prompts, the project's
  development region, and the internal StoreKit product labels are now English.
  The German product texts stay in place as the German localization.

### Fixed

- The plus on an empty training plan does something. It was a decorative icon
  next to "No workout put together yet", so the one obvious thing to tap did
  nothing; it now opens the exercise picker, and the text below it says so.

- The progress ring no longer shows a pale dot at the twelve o'clock position.
  Its angular gradient wrapped the full turn, so the seam between its opaque
  and translucent ends sat exactly under the round cap at the start of the arc.
  At 0 % the arc is left out entirely, because a round cap on a zero-length
  trim still paints a dot.
- Muscle groups at 0 % no longer show a sliver of the filled bar. The bar was
  drawn with width 0, and a rounded rectangle narrower than its corner radius
  still renders a hairline of antialiased colour. The fill is now omitted at 0
  and clipped to the track, which also keeps it inside the track when a group
  is trained beyond its planned sets.

## [26.08] - 2026-08-08

### Added

- Standalone strength workouts on Apple Watch without requiring an active
  iPhone connection.
- Live heart rate, active calorie, and workout duration tracking through
  HealthKit on Apple Watch.
- Watch controls for pausing a workout, editing the current set, adjusting or
  skipping rest timers, and switching between exercises.
- Reliable deferred WatchConnectivity delivery when the iPhone is temporarily
  unavailable.
- Per-machine weight step, configurable for every exercise under Device →
  Weight. Presets follow the selected unit (0.5–20 kg or 1–45 lbs) and the
  stored value survives a unit switch.

### Changed

- Reworked the Apple Watch interface for legibility: solid cards instead of
  translucent material on the black background, tappable exercise rows, larger
  minimum tap targets, and readable contrast on the pause button.
- The plus and minus buttons and the Digital Crown on Apple Watch now move the
  weight by the machine's own step, snapping to the next reachable notch.

- Finished Watch workouts now send their measured duration, active calories,
  HealthKit state, and workout identifier back to the iPhone history.
- The iPhone app embeds the Watch app and keeps Home Assistant entities in sync
  through idempotent history uploads.
- Project documentation, release guidance, source comments, fallback system
  messages, and development-region defaults now use English.
- All app targets now share marketing version `26.08` and build number `2`.

### Fixed

- Rest-timer completion now provides haptic feedback on Apple Watch.
- Watch commands are queued until connectivity is active instead of being
  silently dropped.
- The set editor on Apple Watch no longer wraps its stepper labels across
  several oversized lines, which made reps and weight unreadable and the
  controls hard to hit.
- The rest timer's skip button is no longer covered by the page indicator dots.

## [1.0] - 2026-08-06

### Fixed

- Set input fields remain tappable while the keyboard is open.
- Tapping a set value selects its contents, and weights no longer require two
  decimal places in compact fields.

### Added

- Native iPhone and iPad workout tracking with Live Activities.
- Apple Watch companion app, Apple Health export, CSV export, and optional
  Home Assistant integration through HealthPit.
- Multilingual interface support and optional StoreKit contributions.
