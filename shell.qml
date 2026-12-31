//@ pragma UseQApplication
import QtQuick
import QtQml
import Quickshell
import Quickshell.Services.Notifications
import "."

ShellRoot {

    ModuleClipboard {}

    ModuleAudioMixer {}

    ModuleSystemd {}

    ModuleEmojies {}

    ModuleTranslator {}

    ModuleOsdWrapper {}

    ModuleNotificationPopups {}

    ModuleBarWrapper {}

    ModuleOmnibox {}

    ModuleKeybinds {}

    ModuleControlCenter {}

    ModuleWallpaperSelector {}

    ModuleMusicPlayer {}

    ModuleNowPlaying {}

    ModulePowerMenu {}

    ModuleSettings {}

    PersistentProperties {
        reloadableId: "dndState"

        property bool enabled: false

        onLoaded: {
            const persisted = enabled;
            if (persisted)
                ServiceNotifs.setDnd(true);
            enabled = Qt.binding(() => ServiceNotifs.dnd);
        }
    }

    NotificationServer {
        id: notificationServer

        actionsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notification => {
            if (ServiceNotifs.addNotification(notification))
                notification.tracked = true;
        }
    }

    // QML singletons are created on first reference. Touching every one here
    // makes all eager data loads (music library, wallpapers, emoji/clipboard
    // history, palettes, lyrics cache, ...) happen at shell startup instead of
    // when a popup is first opened.
    QtObject {
        id: serviceBootstrap

        Component.onCompleted: {
            const eager = [ServiceColors, ServiceEmojies, ServiceClipboard, ServiceNotifs, ServiceAudio, ServiceBrightness, ServiceKeyboard, ServicePlayerctl, ServiceTranslator, ServicePlayers, ServiceTime, ServiceNetwork, ServiceHypr, ServiceOmnibox, ServiceScreenRecorder, ServiceSystemUsage, ServiceNetworkStatus, ServiceControlCenter, ServicePowerProfile, ServiceBar, ServiceKeybinds, ServiceWallpaperSelector, ServiceMatugenPreview, ServiceVpn, ServiceMusic, ServiceCava, ServiceLyrics, ServicePowerMenu, ServiceWallpaperPalette, ServiceWallpaperThumbs, ServiceScreens, ServiceExternalApps, ServiceShellState, ServiceOsd, ServicePopupController, ServiceWallpapers, ServiceArtAccent, ServiceNowPlayingSession, ServiceBattery, ServiceBluetooth, ServiceSystemTray, ServiceKdeConnect, ServiceSystemd, ServiceSettings];
            if (eager.length !== 44)
                console.warn("service bootstrap incomplete");
        }
    }
}
