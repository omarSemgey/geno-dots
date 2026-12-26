import QtQuick

// Common shape for every omnibox mode. The service only knows this contract,
// so modes can be added without touching the window or the delegate.
QtObject {
    id: root

    property string modeId: ""
    property string icon: ""
    property string placeholder: ""
    property bool compact: false
    property bool active: false
    property string query: ""

    // Non-visual children (history file, search process, debounce timer).
    property list<QtObject> objects: []
    default property alias children: root.objects

    readonly property var metadata: ({
            id: root.modeId,
            icon: root.icon,
            placeholder: root.placeholder,
            compact: root.compact
        })

    // Called when the mode becomes active or its shared query changes.
    function refresh() {
    }

    // Called only for the activation path owned by this mode.
    function launched(entry) {
    }

    // Used when a mode has no result rows and Enter should act on the query
    // itself. Return true when an action was dispatched.
    function activate(query) {
        return false;
    }
}
