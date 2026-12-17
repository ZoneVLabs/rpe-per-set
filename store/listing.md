# Connect IQ Store listing: RPE per Set

Text ready to paste into the upload form at https://apps.garmin.com/developer (Upload an App). Nothing here has
been uploaded.

## Basics

- **App type:** Data field
- **Name:** RPE per Set
- **Category:** Fitness (or Health & Fitness, whichever the form offers)
- **Version:** 1.0.0
- **File:** `bin/rpe-per-set.iq` (build it with `./build.sh store`)
- **Watches:** the 52 products in `manifest.xml`: touchscreen Forerunner, Venu, vívoactive and fēnix watches
  (the form fills them in from the package)
- **Permissions:** FIT file contribution only (FitContributor)

## Short description

Rate each strength set right after you finish it. Your RPE goes into the activity, and Garmin Connect charts it.

## Description

How hard was that set? Note it while you still remember. RPE per Set asks for your rate of perceived exertion
(RPE, 1–10) in the rest after every set of a strength workout, and saves it in the activity.

HOW IT WORKS
• Do a structured strength workout. The field follows it and knows which set you just finished.
• During a set it shows "Set 2 · Can't enter RPE during a set".
• In the rest it asks: "ENTER RPE · Last set · Set 2 · - 8 + · Done". Tap - or + to move the value by 0.5, then tap Done.
• After a superset round it asks for each exercise in turn: "Sub-set 1/2", then "Sub-set 2/2".
• The value starts at the RPE you gave the same exercise last time, so most sets need one tap or two.
• Skip the prompt and nothing is saved. The field never records an RPE you didn't enter.
• Without a workout (a plain Strength activity), it asks once in each rest, when you press LAP to end the set.

IN GARMIN CONNECT
• An "RPE per set" chart over the session.
• Average RPE and number of sets rated in the activity summary.
• Every entry, with its time and its place in a superset, is in the FIT file for apps that read it.

SET UP
1. On the watch: Strength → Settings → Data Screens. Add a screen with one field, and choose RPE per Set.
2. Strength → Settings → Touch → On, if your watch has it (Forerunner, fēnix). A data field can only be used by
   touch, and this changes the Strength profile only.
3. In each rest, scroll to the RPE screen, set the value, and tap Done.

The field uses your watch's own colours.

## What's new (1.0.0)

First release: an RPE prompt in the rest after every set and every sub-set of a superset (with or without a
structured workout), an RPE chart, and the average RPE in Garmin Connect.

## Privacy

RPE per Set uses no network, no phone connection, and no personal data. It reads the current workout step, the LAP
presses and the elapsed time from the watch, and writes the RPE you enter into the activity's FIT file. That file
goes to your Garmin Connect account like the rest of the activity. The developer receives nothing.

## Still needed before upload (from you)

- **Screenshots.** Use the watch or the simulator (`monkeydo bin/rpe-per-set.prg fr265`, then File → Save Screen
  Capture; a round AMOLED, a round MIP and a square Venu Sq screen show the range). Take the rest prompt, a superset prompt, "Saved", and the Garmin Connect chart and summary.
- **Store icon or hero image**, if the form asks for one larger than the 60×60 launcher icon in
  `resources/drawables/launcher_icon.png`.
- **Developer name, support email or website**, as you want them shown on the store.
- **Price:** free, unless you decide otherwise.
