// RPE per Set: a data field for the watch's own Strength activity that asks each set's RPE in the rest after it
// (RpeField.mc). A data field gets no buttons, only taps: touch must be on in the Strength profile, and the field
// needs a 1-field data screen (the tap areas are the screen's).

import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RpeApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var field = new RpeField();
        return [field, new RpeDelegate(field)];
    }
}

class RpeDelegate extends WatchUi.InputDelegate {
    private var _field as RpeField;

    function initialize(field as RpeField) {
        InputDelegate.initialize();
        _field = field;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var xy = evt.getCoordinates();
        _field.tap(xy[0], xy[1]);
        return true;
    }
}
