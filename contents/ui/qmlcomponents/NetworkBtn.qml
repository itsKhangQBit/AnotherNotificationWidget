import QtQml 2.15
import QtQuick 2.15
import QtQuick.Layouts 1.15

import org.kde.plasma.core as PlasmaCore

import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.kirigami as Kirigami

import "../funcs.js" as Funcs


MenuButton {
    // all data here is taken from FullPopup.qml
    property var quickmenus: ""
    quickpages: quickmenus
    name: ""
    icon: ""
    page: "wifi"
    activation: false
    quickfunc: () => {
        console.log(wifiCheckVisible, isAirplane, wifiCheckChecked)
        if(!wifiCheckVisible) { return; }
        if(!isAirplane) {
            network.handler.enableWireless(!wifiCheckChecked); 
        } else {
            network.handler.enableAirplaneMode(false);
            PlasmaNM.Configuration.airplaneModeEnabled = false;
        }
    }
}