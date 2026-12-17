// RPE per Set: the field itself. During a set it shows "Set N" and ignores taps. In the rest after a set (or a
// superset round) it asks the RPE of each set just finished, in order:
// ENTER RPE / Last set / Set N · Sub-set 1/2 / - 8 + / Done.
// The value starts at that exercise's last RPE (8 the first time) and moves in 0.5 steps from 1 to 10. Done saves it;
// a value changed but not saved is saved when the next set starts; one never touched is not saved. Without a
// structured workout (a plain Strength activity) the LAP presses mark set and rest (onTimerLap): one RPE per rest.
//
// Saved in the FIT (a data field gets about 32 bytes of FIT data per message):
//   record:  rpe (float, the last RPE saved: Garmin Connect's chart), rpe_n (entries so far), rpe_e and rpe_e2 (the
//            newest entry and the one before it: elapsed seconds << 10 | RPE x2 << 4 | position in the round, 0
//            without a workout). Records come every few seconds (smart recording): two entries between two records
//            both survive, and a jump of more than 2 in rpe_n between records means one was lost.
//   session: rpe_avg (float) and rpe_count: Garmin Connect's activity summary.

import Toybox.Activity;
import Toybox.FitContributor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

const MIN_X10 = 10;
const MAX_X10 = 100;
const STEP_X10 = 5;
const FIRST_X10 = 80;
const FREE = "free";    // the step key of a free workout (no structured workout)

class RpeField extends WatchUi.DataField {
    private var _rpeOut as FitContributor.Field;
    private var _avgOut as FitContributor.Field;
    private var _countOut as FitContributor.Field;
    private var _sum as Number = 0;          // of the RPEs saved, x10
    private var _seqOut as FitContributor.Field;
    private var _entryOut as FitContributor.Field;
    private var _entry2Out as FitContributor.Field;
    private var _entry as Number = 0;
    private var _seq as Number = 0;
    private var _elapsedS as Number = 0;

    // The step the watch is on.
    private var _key as String = "";        // the step polled last (its note, intensity, reps or time)
    private var _active as Boolean = false;
    private var _label as String = "";      // the exercise's name, "" when the watch gives none
    private var _restSeen as Boolean = false;

    // The sets of the round just finished, waiting for their RPE.
    private var _qName as Array<String> = [] as Array<String>;   // "" = no name
    private var _qKey as Array<String> = [] as Array<String>;
    private var _qPos as Array<Number> = [] as Array<Number>;
    private var _qSet as Array<Number> = [] as Array<Number>;
    private var _round as Number = 0;
    private var _value as Number = FIRST_X10;
    private var _touched as Boolean = false;
    private var _lastByName as Dictionary = {};
    private var _lastAny as Number = FIRST_X10;
    private var _sets as Dictionary = {};
    private var _summary as String = "";

    private var _txt as Dictionary = {};     // the screen's words, from resources/strings

    private var _w as Number = 0;
    private var _h as Number = 0;

    function initialize() {
        DataField.initialize();
        _rpeOut = createField("rpe", 0, FitContributor.DATA_TYPE_FLOAT,
            { :mesgType => FitContributor.MESG_TYPE_RECORD, :units => "RPE" });
        _seqOut = createField("rpe_n", 1, FitContributor.DATA_TYPE_UINT16,
            { :mesgType => FitContributor.MESG_TYPE_RECORD });
        _entryOut = createField("rpe_e", 2, FitContributor.DATA_TYPE_UINT32,
            { :mesgType => FitContributor.MESG_TYPE_RECORD });
        _entry2Out = createField("rpe_e2", 3, FitContributor.DATA_TYPE_UINT32,
            { :mesgType => FitContributor.MESG_TYPE_RECORD });
        _avgOut = createField("rpe_avg", 4, FitContributor.DATA_TYPE_FLOAT,
            { :mesgType => FitContributor.MESG_TYPE_SESSION, :units => "RPE" });
        _countOut = createField("rpe_count", 5, FitContributor.DATA_TYPE_UINT16,
            { :mesgType => FitContributor.MESG_TYPE_SESSION });
        _seqOut.setData(0);             // rpe and rpe_avg stay empty until the first RPE: no flat line at 0
        _countOut.setData(0);
        _entryOut.setData(0);
        _entry2Out.setData(0);
        var ids = { :enter => Rez.Strings.EnterRpe, :last => Rez.Strings.LastSet, :set => Rez.Strings.SetN,
            :sub => Rez.Strings.SubSet, :done => Rez.Strings.Done, :busy => Rez.Strings.DuringSet, :screen => Rez.Strings.OneField,
            :saved => Rez.Strings.Saved, :rpe => Rez.Strings.Rpe, :after => Rez.Strings.AfterSet };
        var keys = ids.keys();
        for (var i = 0; i < keys.size(); i += 1) { _txt[keys[i]] = WatchUi.loadResource(ids[keys[i]]); }
    }

    private function t(key as Symbol) as String {
        return _txt[key] as String;
    }

    // ---- the workout's steps ----
    // One signal only: the step the watch is on, polled every second. A set ends when the step changes away from an
    // active one. (onWorkoutStepComplete also fired for the end of a rest, after the next set had begun: every round
    // after the first got one prompt too many.) Steps are told apart by their note, intensity and reps or time, so a
    // superset of two exercises without names still changes step when one ends. Not caught: the same exercise twice
    // in a row without a rest step, which leaves no moment to enter an RPE anyway.

    function compute(info as Activity.Info) as Numeric or Time.Duration or String or Null {
        var e = info.elapsedTime;
        _elapsedS = e == null ? 0 : e / 1000;
        var s = Activity.getCurrentWorkoutStep();
        if (s == null) {
            // Free workout: a Strength activity opens on its first set. From there each LAP press (onTimerLap)
            // switches between set and rest.
            if (!_key.equals(FREE)) { _key = FREE; _active = true; }
            return null;
        }
        if (_key.equals(FREE)) { _key = ""; _active = false; }   // the workout came up late: not a set that ended
        var intensity = s.intensity;
        var active = intensity == Activity.WORKOUT_INTENSITY_ACTIVE || intensity == Activity.WORKOUT_INTENSITY_INTERVAL;
        var key = stepKey(s);
        if (!key.equals(_key)) {
            if (_active) { finished(_label, _key); }
            if (active) {
                startSet();
                _label = stepLabel(s);
            } else if (intensity == Activity.WORKOUT_INTENSITY_REST) {
                _restSeen = true;
            }
            _key = key;
            _active = active;
        }
        return null;
    }

    // Free workout: there is no step to poll, and the watch writes no lap to the FIT. The LAP button ends a set
    // (the rest begins) and starts the next one; the Forerunner 265 calls onTimerLap for both (tested 2026-12-17).
    // onTimerLap2, which tells set start from set stop, needs API 5.2.2, and the Forerunner 265 has 5.2.0.
    function onTimerLap() as Void {
        if (Activity.getCurrentWorkoutStep() != null || !_key.equals(FREE)) { return; }
        if (_active) {
            _active = false;
            _restSeen = true;
            var n = _sets.hasKey(FREE) ? (_sets[FREE] as Number) + 1 : 1;
            _sets[FREE] = n;
            ask("", FREE, 0, n);      // position 0 in the FIT: no workout
        } else {
            startSet();
            _active = true;
        }
        WatchUi.requestUpdate();
    }

    private function stepKey(s as Activity.WorkoutStepInfo) as String {
        var k = (s.notes == null ? "" : s.notes) + "|" + s.intensity;
        var st = s.step;
        if (st instanceof Activity.WorkoutStep) { k += "|" + st.durationType + "|" + st.durationValue; }
        return k;
    }

    private function stepLabel(s as Activity.WorkoutStepInfo) as String {
        var n = s.name;
        if (n != null && n.length() > 0) { return n; }
        return "";   // the watch gives no exercise name today: the screen says "Set N" / "Last set"
    }

    // A set of the current round ends: ask for its RPE.
    private function finished(label as String, key as String) as Void {
        var n = _sets.hasKey(key) ? (_sets[key] as Number) + 1 : 1;
        _sets[key] = n;
        _round += 1;
        ask(label, key, _round, n);
    }

    private function ask(label as String, key as String, pos as Number, setNo as Number) as Void {
        if (_qName.size() == 0) { _value = start(key); _touched = false; }
        _qName.add(label);
        _qKey.add(key);
        _qPos.add(pos);
        _qSet.add(setNo);
        WatchUi.requestUpdate();
    }

    // A set starts. After a rest it begins a new round: a value changed but not saved is saved, the rest dropped.
    private function startSet() as Void {
        if (!_restSeen) { return; }
        _restSeen = false;
        if (_touched && _qName.size() > 0) { save(); }
        _qName = [] as Array<String>;
        _qKey = [] as Array<String>;
        _qPos = [] as Array<Number>;
        _qSet = [] as Array<Number>;
        _round = 0;
        _summary = "";
    }

    private function start(key as String) as Number {
        return _lastByName.hasKey(key) ? _lastByName[key] as Number : _lastAny;
    }

    // ---- input ----

    function tap(x as Number, y as Number) as Void {
        if (_active || _qName.size() == 0 || _w == 0) { return; }
        if (y > _h * 36 / 100 && y < _h * 64 / 100) {
            if (x < _w * 34 / 100) { step(-STEP_X10); }
            else if (x > _w * 66 / 100) { step(STEP_X10); }
        } else if (y >= _h * 66 / 100 && (x - _w / 2).abs() < _w * 30 / 100) {
            save();
        }
    }

    private function step(d as Number) as Void {
        var v = _value + d;
        if (v >= MIN_X10 && v <= MAX_X10) { _value = v; _touched = true; }
        WatchUi.requestUpdate();
    }

    private function save() as Void {
        var key = _qKey[0];
        _seq += 1;
        _rpeOut.setData(_value / 10.0);
        _seqOut.setData(_seq);
        _sum += _value;
        _avgOut.setData(_sum / 10.0 / _seq);
        _countOut.setData(_seq);
        _entry2Out.setData(_entry);
        _entry = (_elapsedS << 10) | ((_value / 5) << 4) | (_qPos[0] & 15);
        _entryOut.setData(_entry);
        _lastByName[key] = _value;
        _lastAny = _value;
        _summary = (_summary.length() > 0 ? _summary + "  " : "") + fmt(_value);
        _qName = _qName.slice(1, null);
        _qKey = _qKey.slice(1, null);
        _qPos = _qPos.slice(1, null);
        _qSet = _qSet.slice(1, null);
        _touched = false;
        if (_qName.size() > 0) { _value = start(_qKey[0]); }
        WatchUi.requestUpdate();
    }

    // ---- drawing ----

    function onUpdate(dc as Graphics.Dc) as Void {
        _w = dc.getWidth();
        _h = dc.getHeight();
        var bg = getBackgroundColor();
        var fg = bg == Graphics.COLOR_BLACK ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        dc.setColor(fg, bg);
        dc.clear();
        var cx = _w / 2;
        if (_w < System.getDeviceSettings().screenWidth * 9 / 10) {
            text(dc, cx, _h / 2, Graphics.FONT_XTINY, t(:screen), fg);
            return;
        }
        if (_active) {
            var n = _sets.hasKey(_key) ? (_sets[_key] as Number) + 1 : 1;
            if (_label.length() > 0) {
                text(dc, cx, _h * 34 / 100, Graphics.FONT_SMALL, fit(dc, _label, Graphics.FONT_SMALL), fg);
                text(dc, cx, _h * 48 / 100, Graphics.FONT_SMALL, t(:set) + " " + n, fg);
            } else {
                text(dc, cx, _h * 44 / 100, Graphics.FONT_SMALL, t(:set) + " " + n, fg);
            }
            text(dc, cx, _h * 64 / 100, Graphics.FONT_XTINY, t(:busy), Graphics.COLOR_LT_GRAY);
            return;
        }
        if (_qName.size() == 0) {
            text(dc, cx, _h * 40 / 100, Graphics.FONT_SMALL, _summary.length() > 0 ? t(:saved) : t(:rpe), fg);
            text(dc, cx, _h * 56 / 100, Graphics.FONT_SMALL, _summary.length() > 0 ? _summary : t(:after), Graphics.COLOR_LT_GRAY);
            return;
        }
        // ENTER RPE / Last set / Set 2 · Sub-set 1/2 (the name instead of "Last set" when the watch gives one)
        var set = _qSet[0] > 0 ? t(:set) + " " + _qSet[0] : "";
        var sup = _round > 1 && _qPos[0] > 0 ? t(:sub) + " " + _qPos[0] + "/" + _round : "";
        var title = _qName[0].length() > 0 ? _qName[0] : t(:last);
        var sub = set + (set.length() > 0 && sup.length() > 0 ? " · " : "") + sup;
        // The header says what this screen is for: green like Done (dark green on a light background, to stay legible).
        // At 10 % of the height, or higher where the fonts are tall for the screen (Venu Sq 2), so it never touches
        // the title.
        var hy = _h * 20 / 100
            - (Graphics.getFontHeight(Graphics.FONT_SMALL) + Graphics.getFontHeight(Graphics.FONT_XTINY)) / 2;
        if (hy > _h * 10 / 100) { hy = _h * 10 / 100; }
        text(dc, cx, hy, Graphics.FONT_XTINY, t(:enter),
            bg == Graphics.COLOR_BLACK ? Graphics.COLOR_GREEN : Graphics.COLOR_DK_GREEN);
        text(dc, cx, _h * 20 / 100, Graphics.FONT_SMALL, fit(dc, title, Graphics.FONT_SMALL), fg);
        if (sub.length() > 0) { text(dc, cx, _h * 31 / 100, Graphics.FONT_XTINY, fit(dc, sub, Graphics.FONT_XTINY), Graphics.COLOR_LT_GRAY); }
        text(dc, cx, _h / 2, Graphics.FONT_NUMBER_MEDIUM, fmt(_value), fg);
        sign(dc, _w * 16 / 100, _h / 2, false, _value > MIN_X10 ? fg : Graphics.COLOR_DK_GRAY);
        sign(dc, _w * 84 / 100, _h / 2, true, _value < MAX_X10 ? fg : Graphics.COLOR_DK_GRAY);
        var bw = _w * 44 / 100;
        var bh = _h * 13 / 100;
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - bw / 2, _h * 72 / 100, bw, bh, bh / 2);
        text(dc, cx, _h * 72 / 100 + bh / 2, Graphics.FONT_SMALL, t(:done), Graphics.COLOR_BLACK);
    }

    private function text(dc as Graphics.Dc, x as Number, y as Number, font as Graphics.FontType, s as String, color as Graphics.ColorType) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, s, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // A "-" or "+" drawn as bars, so it looks the same whatever the watch's fonts.
    private function sign(dc as Graphics.Dc, x as Number, y as Number, plus as Boolean, color as Graphics.ColorType) as Void {
        var s = _w * 6 / 100;          // half the bar's length
        var t = _w * 2 / 100;          // the bar's thickness
        if (t < 3) { t = 3; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - s, y - t / 2, 2 * s, t);
        if (plus) { dc.fillRectangle(x - t / 2, y - s, t, 2 * s); }
    }

    // The text cut with "…" to 80 % of the width.
    private function fit(dc as Graphics.Dc, s as String, font as Graphics.FontType) as String {
        var max = _w * 80 / 100;
        if (dc.getTextWidthInPixels(s, font) <= max) { return s; }
        var t = s;
        while (t.length() > 1 && dc.getTextWidthInPixels(t + "…", font) > max) { t = t.substring(0, t.length() - 1); }
        return t + "…";
    }

    private function fmt(x10 as Number) as String {
        return (x10 / 10).toString() + (x10 % 10 == 5 ? ".5" : "");
    }
}
