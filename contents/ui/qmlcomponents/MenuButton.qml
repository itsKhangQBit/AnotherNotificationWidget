import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: quickbutton
    spacing: Kirigami.Units.smallSpacing
    property string icon
    property string name
    property string page
    property Item quickpages
    property var quickfunc
    property bool activation
    property bool moreActions: true
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Rectangle {
        id: button
        radius: 4
        Layout.fillWidth: true
        Layout.preferredHeight: width / 2
        Layout.alignment: Qt.AlignHCenter
        color: activation ? Kirigami.Theme.hoverColor : Kirigami.Theme.alternateBackgroundColor
        Behavior on color { ColorAnimation { duration: 150; easing: Easing.OutCubic } }
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
        border.width: 1

        RowLayout {
            spacing: 0
            anchors.fill: parent
            MouseArea {
                id: wifiswitch
                Layout.fillWidth: true
                Layout.fillHeight: true
                hoverEnabled: true
                onClicked: quickfunc()
                onPressed: {
                    wifiswitchOpacitychanger.opacity = 0.2
                    wifiswitchicon.scale = 0.9
                }
                onReleased: {
                    wifiswitchOpacitychanger.opacity = containsMouse ? 0.1 : 0
                    wifiswitchicon.scale = 1
                }
                onCanceled: {
                    wifiswitchOpacitychanger.opacity = 0
                    wifiswitchicon.scale = 1
                }
                onEntered: wifiswitchOpacitychanger.opacity = 0.1
                onExited: wifiswitchOpacitychanger.opacity = 0
                Rectangle {
                    id: wifiswitchOpacitychanger
                    opacity: 0
                    topLeftRadius: 4
                    topRightRadius: moreActions ? 0 : 4
                    bottomLeftRadius: 4
                    bottomRightRadius: moreActions ? 0 : 4
                    anchors.fill: parent
                    color: Kirigami.Theme.highlightedTextColor
                    Behavior on opacity { NumberAnimation { duration: 100 } }
                }
                Kirigami.Icon {
                    id: wifiswitchicon
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutExpo } }
                    anchors.centerIn: parent
                    width: Math.max(parent.height / 2.5, 22)
                    height: width
                    source: icon
                }
            }
            Rectangle {
                width: 1
                Layout.fillHeight: true
                color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
                visible: moreActions
            }
            MouseArea {
                id: wifilistbutton
                Layout.fillWidth: true
                Layout.fillHeight: true
                hoverEnabled: true
                onClicked: quickpages.switchPageto(page)
                visible: moreActions
                onPressed: {
                    wifilistbuttonOpacity.opacity = 0.2
                    wifilisticon.scale = 0.9
                }
                onReleased: {
                    wifilistbuttonOpacity.opacity = containsMouse ? 0.1 : 0
                    wifilisticon.scale = 1
                }
                onCanceled: {
                    wifilistbuttonOpacity.opacity = 0
                    wifilisticon.scale = 1
                }
                onEntered: wifilistbuttonOpacity.opacity = 0.1
                onExited: wifilistbuttonOpacity.opacity = 0
                Rectangle {
                    id: wifilistbuttonOpacity
                    opacity: 0
                    topLeftRadius: 0
                    topRightRadius: 4
                    bottomLeftRadius: 0
                    bottomRightRadius: 4
                    anchors.fill: parent
                    color: Kirigami.Theme.highlightedTextColor
                    Behavior on opacity { NumberAnimation { duration: 100 } }
                }
                Kirigami.Icon {
                    id: wifilisticon
                    anchors.centerIn: parent
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutExpo } }
                    width: Math.max(parent.height / 2.5, 16)
                    height: width
                    source: "arrow-right-symbolic"
                }
            }
        }
    }
    Text {
        text: name
        horizontalAlignment: Text.AlignHCenter
        Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
        elide: Text.ElideRight
        Layout.maximumWidth: button.width
        Layout.fillWidth: true
        color: Kirigami.Theme.textColor
        maximumLineCount: 1
    }
}