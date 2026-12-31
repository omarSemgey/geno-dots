pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import "../.."

// Full-size wallpapers for the selected item and its neighbours are decoded in
// advance. The previous wallpaper stays on screen until the new one is fully
// loaded, then the two cross-fade. This is the behaviour the picker had before
// the two-layer version: stepping through wallpapers is instant and smooth.
Item {
    id: root

    property var model: []
    property int selected: 0
    property bool active: false
    property int shownIndex: -1

    function syncShown() {
        const layer = layers.itemAt(root.selected);
        if (layer && layer.status === Image.Ready && !ServiceWallpaperThumbs.isFailed(root.model[root.selected]?.path))
            root.shownIndex = root.selected;
    }

    onSelectedChanged: root.syncShown()
    onActiveChanged: {
        if (root.active)
            root.syncShown();
        else
            root.shownIndex = -1;
    }
    onModelChanged: root.shownIndex = -1

    Repeater {
        id: layers
        model: root.model

        delegate: Image {
            required property var modelData
            required property int index

            anchors.fill: parent
            source: root.active && !ServiceWallpaperThumbs.isFailed(modelData.path) && Math.abs(index - root.selected) <= 2 ? ServiceWallpaperThumbs.fileUrl(modelData.path) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false // each decoded wallpaper is kept by its own layer
            smooth: true
            mipmap: false
            // Decode only what can be displayed. The original files can be far
            // larger than the screen, which otherwise wastes RAM on load.
            sourceSize: Qt.size(Math.max(1, Math.ceil(root.width * Screen.devicePixelRatio)), Math.max(1, Math.ceil(root.height * Screen.devicePixelRatio)))
            opacity: index === root.shownIndex ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: ComponentMaterial3Anim.feature.wallpaperPreview
                    easing.type: ComponentMaterial3Anim.presets.crossfade.easing
                }
            }

            onStatusChanged: {
                if (status === Image.Error)
                    ServiceWallpaperThumbs.markFailed(modelData.path);
                else if (status === Image.Ready) {
                    ServiceWallpaperThumbs.clearFailed(modelData.path);
                    if (index === root.selected)
                        root.shownIndex = index;
                }
            }
        }
    }
}
