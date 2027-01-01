import QtQml 2.15
import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.bluezqt as BluezQt

import "../funcs.js" as Funcs

MenuButton {
    // Data is taken from FullPopup.qml, i hate Qt QMl's behaviour here
    quickpages: quickpages
    name: Funcs.getBtDevice(btManager).message
    icon: {
        if (BluezQt.Manager.connectedDevices.length > 0) {
            return "network-bluetooth-activated-symbolic";
        }
        if (!BluezQt.Manager.bluetoothOperational) {
            return "network-bluetooth-inactive-symbolic";
        }
        return "network-bluetooth-symbolic";
    }
    page: "bluetooth"
    activation: Funcs.getBtDevice(btManager).active
    quickfunc: () => Funcs.toggleBluetooth(btManager)

    property QtObject btManager : BluezQt.Manager
}