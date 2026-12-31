import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.networkmanager as NMQt
import "components/network" as NetworkComponents
import "qmlcomponents" as Components
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.config as KConfig
import org.kde.coreaddons 1.0 as KCoreAddons

ColumnLayout {
    id: networkPage
    property Item mainLayout
    property var network
    property Item quickpages

    Components.Network {
        id: network
    }

    Component {
        id: networkModelComponent
        PlasmaNM.NetworkModel {}
    }

    property PlasmaNM.NetworkModel connectionModel: null

    PlasmaNM.AppletProxyModel {
        id: appletProxyModel

        sourceModel: fullPopup.connectionModel
    }

    property bool userPasstyping: false

    //headers
    RowLayout {
        id: wifiheaders
        Layout.alignment: Qt.AlignTop
        
        PlasmaComponents.ToolButton {
            icon.name: "arrow-left-symbolic"
            onClicked: quickpages.switchPageto("main")
        }
        PlasmaComponents.Label {
            text: i18n("Networks")
            font.bold: true
            font.pixelSize: Kirigami.Theme.defaultFont.pointSize * 1.5
        }
        /*
        Item { Layout.fillWidth: true }
        PlasmaComponents.ToolButton {
            visible: opacity > 0
            opacity: quickControls.wifi ? 1 : 0
            PlasmaComponents.ToolTip {
                text: i18n("Refresh networks")
            }
            icon.name: "view-refresh-symbolic"
            onClicked: if (quickControls.wifi) controller.refreshwifi()
        }
        PlasmaComponents.Switch {
            checked: quickControls.wifi
            onToggled: {
                controller.setwifionoff(checked)
            }
        }
        */
    }
    NetworkComponents.Toolbar {
        id: toolbar
        Layout.fillWidth: true
        hasConnections: appletProxyModel.count > 0
        handler: network.handler
    }
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property string kcm: "kcm_networkmanagement"
    readonly property bool kcmAuthorized: KConfig.KAuthorized.authorizeControlModule("kcm_networkmanagement")

    property alias handler: network.handler
    property alias nmStatus: network.networkStatus
    property alias availableDevices: network.availableDevices
    property var header: wifiheaders

    PlasmaComponents.ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        ListView {
            id: wifilister
            clip: true
            model: appletProxyModel
            spacing: Kirigami.Units.smallSpacing

            displaced: Transition {
                NumberAnimation { properties: "y"; duration: 250; easing.type: Easing.OutCubic }
            }

            add: Transition {
                NumberAnimation { properties: "height"; duration: 200; from: 0; easing.type: Easing.OutQuad }
                NumberAnimation { properties: "opacity"; duration: 200; from: 0; easing.type: Easing.OutQuad }
            }

            remove: Transition {
                NumberAnimation { properties: "height"; duration: 200; to: 0; easing.type: Easing.OutQuad }
                NumberAnimation { properties: "opacity"; duration: 200; to: 0; easing.type: Easing.OutQuad }
            }

            delegate: PlasmaComponents.ItemDelegate {
                id: wifientry // tryna cook with names

                property bool activating: ConnectionState === PlasmaNM.Enums.Activating
                property bool deactivated: ConnectionState === PlasmaNM.Enums.Deactivated
                property bool passwordIsStatic: (SecurityType === PlasmaNM.Enums.StaticWep || SecurityType == PlasmaNM.Enums.WpaPsk ||
                                                SecurityType === PlasmaNM.Enums.Wpa2Psk || SecurityType == PlasmaNM.Enums.SAE)
                property bool predictableWirelessPassword: !Uuid && Type === PlasmaNM.Enums.Wireless && passwordIsStatic
                property bool showSpeed: ConnectionState === PlasmaNM.Enums.Activated &&
                                        (Type === PlasmaNM.Enums.Wired ||
                                        Type === PlasmaNM.Enums.Wireless ||
                                        Type === PlasmaNM.Enums.Gsm ||
                                        Type === PlasmaNM.Enums.Cdma)

                property real rxSpeed: 0
                property real txSpeed: 0

                onActivatingChanged: {
                    if (ConnectionState === PlasmaNM.Enums.Activating) {
                        ListView.view.forceLayout()
                    }
                }

                function kinect() {
                    if (Uuid || !predictableWirelessPassword || wifientry.passwording) {
                        if (ConnectionState == PlasmaNM.Enums.Deactivated) {
                            if (!predictableWirelessPassword && !Uuid) {
                                network.handler.addAndActivateConnection(DevicePath, SpecificPath)
                            } else if (wifientry.passwording) {
                                if (passwordDialogComponent.password !== "") {
                                    network.handler.addAndActivateConnection(DevicePath, SpecificPath, passwordDialogComponent.password)
                                    //wifientry.customExpandedViewContent = detailsComponent
                                    wifientry.passwording = false
                                }
                            } else {
                                network.handler.activateConnection(ConnectionPath, DevicePath, SpecificPath)
                            }
                        } else {
                            network.handler.deactivateConnection(ConnectionPath, DevicePath)
                        }
                        setDelayModelUpdates(false)
                    } else if (predictableWirelessPassword) {
                        setDelayModelUpdates(true)
                        //wifientry.customExpandedViewContent = passwordDialogComponent
                        wifientry.passwording = true
                    }
                    wifilister.forceLayout()
                }

                function itemText() {
                    if (ConnectionState === PlasmaNM.Enums.Activating) {
                        if (Type === PlasmaNM.Enums.Vpn) {
                            return VpnState
                        } else {
                            return DeviceState
                        }
                    } else if (ConnectionState === PlasmaNM.Enums.Deactivating) {
                        if (Type === PlasmaNM.Enums.Vpn) {
                            return VpnState
                        } else {
                            return DeviceState
                        }
                    } else if (Uuid && ConnectionState === PlasmaNM.Enums.Deactivated) {
                        return LastUsed
                    } else if (ConnectionState === PlasmaNM.Enums.Activated) {
                        /*if (showSpeed) {
                            return i18n("Connected, ↓ %1/s, ↑ %2/s",
                                KCoreAddons.Format.formatByteSize(rxSpeed),
                                KCoreAddons.Format.formatByteSize(txSpeed))
                        } else {
                            */
                            return i18n("Connected")
                        //}
                    }
                    return ""
                }


                function setDelayModelUpdates(delay: bool) {
                    appletProxyModel.setData(appletProxyModel.index(index, 0), delay, PlasmaNM.NetworkModel.DelayModelUpdatesRole);
                }

                property bool passwording: false
                readonly property bool bye: model.removing === true
                property bool isDeactivated: model.ConnectionState === PlasmaNM.Enums.Deactivated

                height: 0
                opacity: 0
                Component.onCompleted: {
                    opacity = Qt.binding(() => bye ? 0 : 1)
                    height = Qt.binding(() => bye ? 0 : passwording ? 84 : 56)
                }
                Behavior on height {
                    NumberAnimation {
                        duration: 250
                        easing.type: bye ? Easing.InQuad : Easing.OutQuad
                        onRunningChanged: {
                            if (!running && wifientry.bye) {
                                fullPopup.removewifi(model.bssid);
                            }
                        }
                    }
                }
                width: wifilister.width
                clip: true

                contentItem: ColumnLayout {
                    RowLayout {
                        Kirigami.Icon {
                            source: model.ConnectionIcon
                            width: Kirigami.Units.iconSizes.small
                            height: width
                        }
                        ColumnLayout {
                            spacing: 0//Kirigami.Units.smallSpacing
                            PlasmaComponents.Label {
                                id: ssidLabel
                                text: model.ItemUniqueName ? model.ItemUniqueName : i18n("Hidden network") + "(" + model.bssid + ")"
                                elide: Text.ElideRight
                                font.weight: isDeactivated ? 400 : 700
                                Layout.fillWidth: true

                                PlasmaComponents.ToolTip {
                                    text: ssidLabel.text
                                    visible: ssidArea.containsMouse
                                }

                                MouseArea {
                                    id: ssidArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }
                            }
                            PlasmaComponents.Label {
                                id: entrydetails
                                text: itemText()
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                visible: text === "" ? 0 : implicitHeight
                                opacity: 0.8

                                PlasmaComponents.ToolTip {
                                    text: itemText()
                                    visible: ssidArea.containsMouse
                                }

                                MouseArea {
                                    id: detailsArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }
                            }
                        }
                        PlasmaComponents.BusyIndicator {
                            Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                            Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                            visible: opacity > 0
                            opacity: activating ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
                            z: 1

                            // Scanning may be too fast to notice. Prolong the animation up to at least `humanMoment`.
                            running: activating || timer.running
                            Timer {
                                id: timer
                                interval: Kirigami.Units.humanMoment
                            }
                        }
                        PlasmaComponents.ToolButton {
                            id: connectbutton
                            text: isDeactivated ? i18n("Connect") : i18n("Disconnect")
                            icon.name: isDeactivated  ? "network-connect-symbolic" : "network-disconnect-symbolic"
                            onClicked: kinect()
                        }
                    }

                    // literally handcoded this section
                    RowLayout {
                        id: passwordDialogComponent
                        visible: opacity > 0
                        opacity: wifientry.passwording ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
                        property alias password: passwordField.text
                        property alias passwordField: passwordField

                        NetworkComponents.PasswordField {
                            id: passwordField

                            Layout.fillWidth: true
                            Layout.leftMargin: Kirigami.Units.gridUnit
                            Layout.rightMargin: Kirigami.Units.gridUnit

                            securityType: SecurityType

                            onAccepted: {
                                stateChangeButton.trigger()
                                connectionItem.customExpandedViewContent = detailsComponent
                            }
                        }
                    }
                }
            }
        }
    }
}