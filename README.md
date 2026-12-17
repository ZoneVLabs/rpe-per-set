# RPE per Set

A Connect IQ data field for the **Strength** activity: right after each set, it asks how hard the set was (RPE, 1–10 in steps of 0.5) and saves the answer in the activity's FIT file. Garmin Connect then shows the RPE as a chart over the session, with the average RPE and the number of sets rated in the activity summary.

It follows the structured strength workout you are doing (one made in Garmin Connect or sent from another app), so it  knows which set you just finished, including the sets of a superset.

## Watches

Touchscreen watches with Connect IQ 3.2 or later, because a data field is used by touch only:

- **Forerunner:** 70, 165 / 165 Music, 170 / 170 Music, 265 / 265S, 570 (42 and 47 mm), 955 / Solar, 965, 970
- **Venu:** Venu, Venu Mercedes-Benz Collection, Venu 2 / 2S / 2 Plus, Venu 3 / 3S, Venu 4 (41 and 45 mm), Venu Sq / Sq Music, Venu Sq 2 / Sq 2 Music, Venu X1
- **vívoactive:** 3 Music, 4 / 4S, 5, 6
- **fēnix:** 7 / 7S / 7X, 7 Pro / 7S Pro / 7X Pro (with and without Wi-Fi), 8 (43 and 47/51 mm, Solar 47 and 51 mm, Pro), 9 (43 and 47/51 mm, Pro 43, 47 and 51 mm, Pro Solar 47 and 51 mm), fēnix E

Not supported: watches without a touchscreen (for example Forerunner 255, 745, 945, fēnix 6), and the vívoactive 3 models older than Connect IQ 3.2. The exact list is `manifest.xml`.

## What you see

| When | Screen |
|---|---|
| During a set | `Set 2` · *Can't enter RPE during a set* (taps are ignored) |
| In the rest after a set | `ENTER RPE` · `Last set` · `Set 2` · `-  8  +` · `Done` |
| After a superset round | `ENTER RPE` · `Last set` · `Set 2 · Sub-set 1/2` · `-  8  +` · `Done`, then Sub-set 2/2 |
| After Done | `Saved` · the round's values (e.g. `8  7.5`), until the next set starts |
| Before the first set | `RPE` · *after a set* |
| In a field of a multi-field screen | *RPE: use a 1-field screen* |

- **Tap − or + (left or right of the value)** to move it by 0.5. **Tap Done** to save it.
- The value starts at the RPE you gave the same exercise last time in the session (8 for the first set).
- A value you changed but didn't save is saved when the next set starts. A value you never touched is not saved, so skipping the prompt never records a made-up RPE.
- Without a structured workout (a plain Strength activity), the field follows the LAP button: it asks once in each rest, for `Last set` · `Set N`, and not during a set.
- The field uses the watch's own colours (dark or light background).

## Setting it up on the watch

1. Install it on the watch (from the Connect IQ Store, or sideload it: see below).
2. On the watch: **Strength → Settings → Data Screens**. Add a screen with **one field**, and set that field to **RPE per Set**.
3. **Strength → Settings → Touch → On**, on watches that have this setting (Forerunner, fēnix). The field is used by touch: a data field can't read the buttons. Turning touch on for the Strength profile alone leaves your runs as they are. Venu and vívoactive watches take touch in every activity.
4. Start a strength workout. In each rest, scroll to the RPE screen, set the value, and tap Done.

## What's saved in the FIT file

A data field gets about 32 bytes of FIT data per message, so the entries are packed into integers.

| Message | Field | Type | Meaning |
|---|---|---|---|
| record | `rpe` | float | The last RPE saved (Garmin Connect's chart) |
| record | `rpe_n` | uint16 | Number of RPEs saved so far |
| record | `rpe_e` | uint32 | The newest entry: `elapsed seconds << 10 \| RPE×2 << 4 \| position in the round` |
| record | `rpe_e2` | uint32 | The entry before it, in the same format |
| session | `rpe_avg` | float | Average RPE of the activity |
| session | `rpe_count` | uint16 | Number of sets rated |

The position in the round is 0 without a workout, 1 for a single set, and 1, 2, ... for the sub-sets of a superset. Records come every few seconds (smart recording). Two entries saved between two records both survive, through `rpe_e` and `rpe_e2`. A jump of more than 2 in `rpe_n` between records means an entry was lost.

To match each entry to its set, compare its elapsed time with the activity's sets or laps.

## Limitations

- Touch must be on for the Strength activity, on watches that have a touch setting per activity.
- The field needs a screen of its own, because the − and + and Done need room.
- The watch doesn't give a data field the names of the exercises in most workouts, so the screen names sets by number, not by exercise.
- Tested on the Forerunner 265, with and without a structured workout. Every other watch builds and runs in the simulator (screen layout and memory checked), but has not been tried on the wrist. In a free workout the field relies on the watch telling it of each LAP press; the Forerunner 265 does.

## Build

Needs the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) (9.x), installed with the SDK Manager, and a developer key. Works on macOS, Linux, and Windows (from Git Bash or WSL).

```sh
./build.sh                 # bin/rpe-per-set.prg for the Forerunner 265
DEVICE=venu3 ./build.sh    # for another watch: any product id in manifest.xml
./build.sh store           # bin/rpe-per-set.iq: the package to upload to the Connect IQ Store
```

- **SDK:** found in the SDK Manager's folder, or from `monkeyc` on your `PATH`. Set `SDK=/path/to/connectiq-sdk` to choose one.
- **Key:** read from `KEY` (default `developer_key.der` in this folder). It is never committed: see `.gitignore`. To make one:

  ```sh
  openssl genrsa -out developer_key.pem 4096
  openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
  ```

## Sideload over USB

- **Windows:** plug in the watch, open it in Explorer, and copy `bin/rpe-per-set.prg` into `GARMIN\Apps`.
- **macOS and Linux:** the watch is an MTP device. Install libmtp and pkg-config (macOS: `brew install libmtp pkg-config`; Debian/Ubuntu: `apt install libmtp-dev mtp-tools pkg-config`), then:

  ```sh
  ./install.sh                 # or DEVICE=<product id> ./install.sh
  ```

  Plain `mtp-sendfile` can't write into `GARMIN/Apps`, so `tools/mtp_send.c` sends the file into that folder by its id. Quit Garmin Express first, and unmount the watch if your file manager opened it: either holds the USB
  connection.

When you unplug the watch, it installs the field. If the field shows the Connect IQ icon instead of its screen, it crashed: the watch's log is `GARMIN/Apps/LOGS/CIQ_LOG.YML` (on macOS and Linux, read it with `mtp-files` and `mtp-getfile <id> <file>`).

## Files

```
manifest.xml                       app id, watches, the FitContributor permission
source/RpeApp.mc                   the app: passes taps to the field
source/RpeField.mc                 the field: follows the workout, draws the screen, writes the FIT fields
resources/strings/strings.xml      every word on the screen and in Garmin Connect
resources/fit/fitcontributions.xml how Garmin Connect shows the FIT fields
store/listing.md                   the Connect IQ Store listing
build.sh, install.sh                build, and sideload over USB
tools/mtp_send.c                   USB upload helper (macOS, Linux)
```
