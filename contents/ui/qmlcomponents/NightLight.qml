import QtQml 2.15
import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.0

import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils

import "../lib" as Lib

import org.kde.plasma.private.brightnesscontrolplugin


MenuButton {
    id: nightLight

    Layout.fillHeight: true
    Layout.fillWidth: true

    activation: control.enabled && !control.inhibited
    moreActions: true
    page: "nightlight"
    name: i18n("Night Light")

    property var control

    icon: (control.enabled && !control.inhibited) ? "redshift-status-on" : "redshift-status-off"

    quickfunc: function() {
        if (!control.enabled) {
            KCMUtils.KCMLauncher.openSystemSettings("kcm_nightlight");
            return;
        }
        if (typeof NightLightInhibitor !== "undefined") NightLightInhibitor.toggleInhibition();
        else control.toggleInhibition();
    }
}
