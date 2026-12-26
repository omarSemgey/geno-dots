pragma ComponentBehavior: Bound

import QtQuick
import "../.."

// Thin view: backend resolution, accent extraction and IPC live in
// ServiceNowPlayingSession / ServiceArtAccent.
ModulePlayerWindow {
    id: root

    backend: ServiceNowPlayingSession
    shown: ServiceNowPlayingSession.visible
    screenName: ServiceNowPlayingSession.screenName
    keyboardExclusive: false

    onCloseRequested: ServiceNowPlayingSession.hide()
}
