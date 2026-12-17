# Changelog

## 1.0.0 (2026-12-17)

First release.

- Asks for the RPE of each set in the rest after it: `ENTER RPE` · `Last set` · `Set N` · `- 8 +` · `Done`.
- Supersets: one prompt per sub-set (`Sub-set 1/2`, `Sub-set 2/2`), one round at a time.
- Without a structured workout, it follows the LAP button: one prompt in each rest, none during a set.
- The value starts at the exercise's last RPE in the session, and moves in steps of 0.5 from 1 to 10.
- Garmin Connect: an RPE chart, and the average RPE and number of sets rated in the activity summary.
- Every entry is in the FIT file (`rpe_e`, `rpe_e2`, packed), for apps that read it.
- Touchscreen Forerunner, Venu, vívoactive and fēnix watches (see the README).
