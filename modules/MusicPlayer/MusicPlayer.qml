pragma ComponentBehavior: Bound

import QtQuick
import "../.."

ModulePlayerWindow {
    id: root

    backend: ServiceMusic
    shown: ServiceMusic.windowVisible
    screenName: ServiceMusic.windowScreen

    onAboutToShow: ServiceMusic.activate()
    onCloseRequested: ServiceMusic.hideWindow()
}
