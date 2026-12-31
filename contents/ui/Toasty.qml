import QtQuick
import org.kde.plasma.core as PlasmaCore
import QtQuick.Layouts
import QtQuick.Window
import Qt5Compat.GraphicalEffects 1.15 // dude Qt didn't port it to Qt 6??
import QtQuick.Effects // oh damn
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.ksvg as KSvg
import "blur"

PlasmaCore.Dialog {
    id: root

    property var notifIndex: 0
    property var activeIds: []
    property var popdirection: 0
    readonly property bool exists: activeIds.includes(notifIndex)
    onExistsChanged: {
        if (!exists) destroyme()
    }
    property bool closing: false
    property int timeoutinterval: 3000
    property int targetY: 60
    property int radius: 6
    property int notifWidth: 390
    property var model: win11Notif
    property string imgURL: (model.urls && model.urls.length > 0) ? model.urls[0].toString() : ""
    property int baseHeight: 145
    property real notifHeight: {
        var thumbHeight = 375
        var noExpandHeight =  (imgURL !== "" && imgURL !== undefined) ? thumbHeight : baseHeight
        return Math.max(contents.implicitHeight + timeoutDisplay.implicitHeight + Kirigami.Units.largeSpacing * 2, noExpandHeight)
    }
    property var actions: []

    function updateBlur() {
        if (!root.visible) return;
        var s = toastBackground.scale;
        var w = notifRoot.width * s;
        var h = notifRoot.height * s;
        var x = (root.width - w) / 2;
        var y = (root.height - h) / 2;
        BgBlur.setBlur(root, x, y, w, h, root.radius * s);
    }
    onWidthChanged: updateBlur()

    function qtOpexExternal(id, urls) {
        var itemIndex = win11Notif.index(id, 0);

        // is itemIndex a real item?
        if (!itemIndex.valid) {
            console.log("Oh shoot, notification is deleted");
            // we want to close the notifications right away, it's deleted!! return;
            destroyme()
        }
        if (urls && urls.length > 0) {
            Qt.openUrlExternally(urls[0]);
        }
    }

    signal killme(var toasty)
    signal reCalculatePos(var toasty)

    onHeightChanged: {
        Qt.callLater(() => {
            reCalculatePos(root)
            updateBlur()
        })
    }

    flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus // no focus no steal Dream Isla- keyboard*
    location: switch(popdirection) {
        case 0: return PlasmaCore.Types.TopEdge
        case 1: return PlasmaCore.Types.BottomEdge
        case 2: return PlasmaCore.Types.LeftEdge
        case 3: return PlasmaCore.Types.RightEdge
        default: return PlasmaCore.Types.TopEdge
    }
    backgroundHints: PlasmaCore.Dialog.NoBackground
    type: PlasmaCore.Dialog.Notification

    width: root.notifWidth
    height: root.notifHeight

    onVisibleChanged: {
        if (visible) {
            // code taken from menu 11 enhanced
            updateBlur()
            root.x = Screen.width - root.width - Kirigami.Units.largeSpacing;
            y = targetY

            if (model.closable) timeoutTimer.start();
        }
    }

    onTargetYChanged: {
        y = targetY
        Qt.callLater(updateBlur)
    }

    Behavior on y { id: animY; enabled: false; NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }
    Component.onCompleted: Qt.callLater(function() {
        animY.enabled = true
        notifRoot.opacity = 1.0;
    })

    Behavior on height {
        NumberAnimation { duration: 200; easing.type: Easing.OutQuad }
    }

    hideOnWindowDeactivate: true

    function show() {
        notifRoot.opacity = 0.0;
        Qt.callLater(function() {
            root.visible = true;
            updateBlur()
        });
    }

    function destroyme() {
        if (root.closing) return;
        root.closing = true;
        notifRoot.opacity = 0.0;
        Qt.callLater(function() {
            exiter.start();
        })
    }

    mainItem: KSvg.FrameSvgItem {
        id: toastBackground
        imagePath: "dialogs/background"

        scale: 1
        clip: true

        onScaleChanged: root.updateBlur()

        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutQuad } }
         
        // don't let the bars poke out
        Rectangle {
            id: roundMask
            anchors.fill: notifRoot
            radius: root.radius
            visible: false
            layer.enabled: true
        }
        MouseArea {
            clip: true
            id: notifRoot
            width: root.notifWidth
            height: root.notifHeight
            anchors.margins: 8

            hoverEnabled: true
            preventStealing: true
            propagateComposedEvents: true

            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: roundMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            onPressed: {
                toastBackground.scale = 0.9
            }
            onClicked: {
                if (root.model.hasDefaultAction) {
                    win11Notif.invokeDefaultAction(win11Notif.index(model.index, 0), NotificationManager.Notifications.Close)
                }
                else try {
                    win11Notif.invokeAction(win11Notif.index(root.model.index, 0), root.model.actionNames[1], NotificationManager.Notifications.Close)
                } catch(e) {
                    qtOpexExternal(model.index, model.urls)
                }
                destroyme()
            }
            onReleased: { 
                toastBackground.scale = 1.0
                if (!root.closing && !notifRoot.containsMouse && model.closable) timeoutTimer.start();
            }
            onCanceled: { toastBackground.scale = 1.0; if (model.closable) timeoutTimer.start(); }
            onEntered: {
                if (!root.closing) {
                    timeoutTimer.stop(); // you hover you stop clok if time != 0
                }
            }
            onExited: {
                // prevent you from stop notif from byeing (only restart the clock if there's still time)
                if (!root.closing) {
                    if (model.closable && !pressed && !containsMouse) timeoutTimer.start();
                }
            }

            Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutQuad } }
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

            Timer {
                id: timeoutTimer
                interval: timeoutinterval
                running: model.closable
                onTriggered: {
                    destroyme()
                }
                onRunningChanged: {
                    if (running) {
                        timeoutAnim.start()
                        resetAnim.stop()
                    } else if(!running) {
                        timeoutAnim.stop()
                        resetAnim.start()
                    }
                }
            }

            Timer {
                id: exiter
                interval: 0
                running: false
                repeat: false
                onTriggered: {
                    root.visible = false;
                    root.destroy()
                    killme(root)
                    root.destroy()
                }
            }

            ColumnLayout {
                id: contents
                anchors.fill: parent

                Component.onCompleted: {
                    timeoutDisplay.value = 3000
                }

                Rectangle {
                    id: timeoutDisplay
                    Layout.preferredHeight: 2
                    Layout.alignment: Qt.AlignRight | Qt.AlignTop
                    color: Kirigami.Theme.focusColor
                    property int value: 0
                    width: value / timeoutinterval * contents.width
                    height: 1

                    NumberAnimation { // smooth countdown
                        id: timeoutAnim
                        target: timeoutDisplay
                        property: "value"
                        from: timeoutinterval
                        to: 0
                        duration: timeoutinterval
                        easing.type: Easing.Linear
                        running: false
                    }

                    NumberAnimation { // smooth countUP
                        id: resetAnim
                        target: timeoutDisplay
                        property: "value"
                        to: timeoutinterval
                        duration: {
                            var dist = to - timeoutDisplay.value
                            var fullDist = timeoutinterval
                            var stdDuration = 200

                            if (fullDist <= 0) return stdDuration;
                            if (dist <= 0) return 0;

                            var distRatio = dist / fullDist
                            var x = Math.pow(distRatio, 0.25);
                            x = Math.max(0, Math.min(1, x));

                            return x * stdDuration
                        }
                        easing.type: Easing.OutQuart
                        running: false
                    }
                }

                ColumnLayout {
                    id: toastArea
                    Layout.margins: Kirigami.Units.mediumSpacing

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: spectacleThumb.visible ? (root.notifWidth * 9 / 16) : 0
                        radius: 4
                        Image {
                            id: pillarEcho // you get what I'm doing
                            width: parent.width
                            height: parent.height
                            source: (imgURL !== undefined) ? imgURL : ""
                            visible: imgURL !== ""
                            fillMode: Image.PreserveAspectCrop
                        }

                        FastBlur {
                            source: pillarEcho
                            anchors.fill: pillarEcho
                            radius: 32
                            visible: pillarEcho.visible
                        }

                        Image {
                            width: parent.width
                            height: parent.height
                            id: spectacleThumb // mfer really used Spectacle for this
                            source: (imgURL !== undefined) ? imgURL : ""
                            visible: imgURL !== ""
                            fillMode: Image.PreserveAspectFit // you can see your thumbnails fully
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        anchors.margins: 12
                        spacing: 12

                        Kirigami.Icon {
                            source: model.iconName || "notifications-symbolic"
                            Layout.preferredWidth: Kirigami.Units.iconSizes.large
                            Layout.preferredHeight: width
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            spacing: 2

                            PlasmaComponents.Label {
                                text: model.applicationName
                                font.bold: true
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            PlasmaComponents.Label {
                                text: model.summary
                                font.bold: true
                                elide: Text.ElideRight
                                font.pixelSize: 16
                                Layout.fillWidth: true
                            }

                            PlasmaComponents.Label {
                                id: notifContents //literally text
                                text: model.body
                                onLinkActivated: (link) => {
                                    Qt.openUrlExternally(link);
                                }
                                HoverHandler {
                                    id: hoverHandler
                                    cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                                }
                                opacity: 0.8
                                wrapMode: Text.WordWrap
                                elide: Text.ElideRight
                                // this guy doesn't know about object shows because he's in Vietnam and speaks Vietnamese!
                                // ...what is object show? left the community
                                maximumLineCount: toolButtons.expandDelegate ? 2763 : 4
                                Layout.fillWidth: true
                            }
                        }

                        ColumnLayout {
                            id: toolButtons
                            Layout.fillHeight: true
                            property bool expandDelegate: false
                            PlasmaComponents.ToolButton {
                                icon.name: "window-close"
                                visible: model.closable
                                Layout.alignment: Qt.AlignTop
                                onClicked: {
                                    if (typeof win11Notif !== "undefined") { // no nonexisty- sorry, technical term: nullify
                                        notifRoot.opacity = 0
                                        destroyme()
                                    }
                                }
                            }
                            Item { Layout.fillHeight: true }
                            PlasmaComponents.ToolButton {
                                icon.name: toolButtons.expandDelegate ? "arrow-up-symbolic" : "arrow-down-symbolic"
                                visible: notifContents.truncated ? true : toolButtons.expandDelegate // this is more readable
                                onClicked: {
                                    toolButtons.expandDelegate = !toolButtons.expandDelegate
                                }
                                PlasmaComponents.ToolTip {
                                    text: i18n("Expand notification")
                                }
                            }
                        }
                    }

                    PlasmaComponents.ProgressBar {
                        Layout.fillWidth: true
                        from: 0
                        to: 100
                        value: (model.percentage !== undefined) ? model.percentage : 0
                        indeterminate: (model.jobDetails !== undefined) ? (parseInt(model.jobDetails.speed, 10) === 0) : true
                        visible: !model.closable
                        Behavior on value { NumberAnimation { duration: 200; easing.type: Easing.OutQuart } }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: model.actionNames.length > 0
                        Repeater {
                            model: root.model.actionNames
                            delegate: PlasmaComponents.Button {
                                Layout.fillWidth: true
                                text: root.model.actionLabels[index]
                                onClicked: {
                                    let action = root.model.actionNames[index];
                                    let behavior = root.model.resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close;
                                    win11Notif.invokeAction(win11Notif.index(root.model.index, 0), action, behavior)
                                    destroyme()
                                }
                            }
                        }
                        // fuck ai code
                    }
                }
            }
        }
    }
}
