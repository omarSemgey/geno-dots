pragma Singleton

import QtQuick
import Quickshell

// Shared query / selection / focus-generation state for the search popups.
// Each popup has a name; views bind to query(name)/selected(name) and never
// own this state themselves. This removes the duplicated focus race guards.
Singleton {
    id: root

    // name -> { query, selected, token }
    property var _states: ({})

    function _blank() {
        return {
            query: "",
            selected: 0,
            token: 0
        };
    }

    function state(name) {
        return root._states[name] ?? root._blank();
    }

    function query(name) {
        return root.state(name).query;
    }

    function selected(name) {
        return root.state(name).selected;
    }

    function token(name) {
        return root.state(name).token;
    }

    function _put(name, patch) {
        const current = root.state(name);
        const next = Object.assign({}, root._states);
        next[name] = Object.assign({}, current, patch);
        root._states = next;
    }

    function setQuery(name, value) {
        root._put(name, {
            query: value ?? "",
            selected: 0
        });
    }

    function setSelected(name, value) {
        root._put(name, {
            selected: Math.max(0, Number(value) || 0)
        });
    }

    function move(name, delta, count) {
        if (!count || count <= 0)
            return;
        const index = root.selected(name);
        root.setSelected(name, (index + delta + count) % count);
    }

    function clamp(name, count) {
        const limit = Math.max(0, (count || 0) - 1);
        if (root.selected(name) > limit)
            root.setSelected(name, limit);
    }

    // Bumping the token lets a view focus its field only for the newest open.
    function requestFocus(name) {
        root._put(name, {
            token: root.token(name) + 1
        });
    }

    function reset(name) {
        root._put(name, {
            query: "",
            selected: 0,
            token: root.token(name) + 1
        });
    }

    function clear(name) {
        root._put(name, root._blank());
    }
}
