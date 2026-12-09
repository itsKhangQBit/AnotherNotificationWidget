import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.coreaddons 1.0 as KCoreAddons
import org.kde.kirigami as Kirigami
import Qt5Compat.GraphicalEffects 1.15
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.plasma5support as Plasma5Support
import "funcs.js" as Funcs
import "qmlcomponents" as Components
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.networkmanager as NMQt
import org.kde.kcmutils as KCMUtils

// This source code was made with Rubber Duck Debugging™ (joke, the Duck is an AI and I roasted the duck for dinner..!?)

Item {
id: fullPopup
    implicitWidth: Math.max(mainLayout.width, 300)
    implicitHeight: Math.max(mainLayout.height, 200)

    Layout.preferredWidth: fullPopup.implicitWidth + Kirigami.Units.smallSpacing
    Layout.preferredHeight: fullPopup.implicitHeight + Kirigami.Units.smallSpacing
    Layout.minimumWidth: fullPopup.implicitWidth + Kirigami.Units.smallSpacing
    Layout.minimumHeight: fullPopup.implicitHeight + Kirigami.Units.smallSpacing
    property var appletroot: "root"

    Binding {
        target: fullPopup.appletroot
        property: "networkicon"
        value: network.activeConnectionIcon
    }

    Binding {
        target: fullPopup.appletroot
        property: "volumeicon"
        value: volumeControl.getVolumeIcon()
    }

    Components.Network {
        id: network
    }

    Component {
        id: networkModelComponent
        PlasmaNM.NetworkModel {}
    }

    property PlasmaNM.NetworkModel connectionModel: null

    property var testmodel: null

    Component.onCompleted: {
        fullPopup.connectionModel = networkModelComponent.createObject(networkPage);
    }

    function qtOpexExternal(id, urls) {
        var itemIndex = win11Notif.index(id, 0);

        // is itemIndex a real item?
        if (!itemIndex.valid) {
            console.log("Notification is deleted :(");
            return;
        }
        if (urls && urls.length > 0) {
            Qt.openUrlExternally(urls[0]);
        }
    }

    // had to make this so listview won't reload model...
    ListModel {
        id: wifiListModel
    }

    function removewifi(bssid) {
        for (let wifiselected = 0; wifiselected < wifiListModel.count; wifiselected++) {
            if (wifiListModel.get(wifiselected).bssid === bssid) {
                wifiListModel.remove(wifiselected);
                break;
            }
        }
    }

    // luckily the commands already parsed stuff for us!
    function updateWeeFeelist(parsedList) {
        return;
        try {
            let wifis = [];
            let bssids = parsedList.map(item => item.bssid) // we can map!?

            //remove if wifi is gone, bottom2top
            for (let wifiModelcount = wifiListModel.count - 1; wifiModelcount >= 0; wifiModelcount--) {
                let currentBssid = wifiListModel.get(wifiModelcount).bssid
                if (bssids.indexOf(currentBssid) === -1) wifiListModel.setProperty(wifiModelcount, "removing", true)
            }

            // add new wifis
            for (let wificount = 0; wificount < parsedList.length; wificount++) {
                let exist = false;
                // scrolls thru wifiListModel to find existing wifi
                for (let wifiModelcount = 0; wifiModelcount < wifiListModel.count; wifiModelcount++) {
                    if (wifiListModel.get(wifiModelcount).bssid === parsedList[wificount].bssid) {
                        exist = true;
                        // we update the signal strength
                        if (wifiListModel.get(wifiModelcount).signal !== parsedList[wificount].signal) wifiListModel.setProperty(wifiModelcount, "signal", parsedList[wificount].signal)
                        break;
                    }
                }
                if (!exist) {
                    wifiListModel.append({
                        "ssid": parsedList[wificount].ssid,
                        "bssid": parsedList[wificount].bssid,
                        "signal": parsedList[wificount].signal,
                        "security": parsedList[wificount].security,
                        "connected": false,
                        "removing": false // add this so we can animate wifi, check out the battery project's SleepBlocker.qml for more
                    })
                }
            }

            // final sort (based on signal)
            // this is bubble sort, wifi list is not a bunch like 2763... so sorting time might be the same as more efficient ones
            for (let wifi1 = 0; wifi1 < wifiListModel.count - 1; wifi1++) {
                for (let wifi2 = wifi1 + 1; wifi2 < wifiListModel.count; wifi2++) {

                    let signal1 = wifiListModel.get(wifi1).signal;
                    let signal2 = wifiListModel.get(wifi2).signal;

                    if (signal2 > signal1) {
                        wifiListModel.move(wifi2, wifi1, 1); // so this is move element2 (only element2 because 1) to element1
                    }
                }
            }
            for (let wifiselected = wifiListModel.count - 1; wifiselected >= 0; wifiselected--) {
                // guilty until innocent ahh style
                wifiListModel.setProperty(wifiselected, "connected", false)
                if (wifiListModel.get(wifiselected).bssid === quickControls.wifistat.bssid) {
                    wifiListModel.setProperty(wifiselected, "connected", true);
                    wifiListModel.move(wifiselected, 0, 1)
                    // what if edge cases, someone has 2 wifi cards!? then they can connect 2 wifis at the same time!?!? so I won't break
                }
            }

            /* debugging stuff
            let debugList = [];
            for (let i = 0; i < wifiListModel.count; i++) {
                let item = wifiListModel.get(i);
                debugList.push({
                    "ssid": item.ssid,
                    "bssid": item.bssid,
                    "signal": item.signal,
                    "security": item.security,
                    "connected": item.connected,
                    "removing": item.removing
                });
            }
            console.log("--- CURRENT WIFI MODEL LOG ---");
            console.log(JSON.stringify(debugList, null, 2));
            console.log("------------------------------");
            */

        } catch(e) {
            console.log("Sum Ting Wong, Hoo Lee Fuk: [" + e + "]"); // dark joke, asiana airlines 214
        }
    }

    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        clip: true
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        // headers
        RowLayout {
            Layout.fillWidth: true

            PlasmaComponents.Label {
                text: i18n("Notifications")
                font.bold: true
                font.pixelSize: Kirigami.Theme.defaultFont.pointSize * 1.5
            }

            Item { Layout.fillWidth: true }

            PlasmaComponents.Button {
                text: i18n("Clear All")
                icon.name: "edit-clear-all"
                opacity: (notifListView.count > 0) ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 100
                        easing.type: Easing.InOutCubic
                    }
                }
                onClicked: {
                    for (let i = notifListView.count - 1; i >= 0; --i) {
                        win11Notifications.close(win11Notifications.index(i, 0))
                    }
                    //win11Notif.clear(NotificationManager.Notifications.ClearExpired) // func from qmltypes file of course, we clear all here
                }
            }
        }

        Item {
            //=============================================\\
            // PART 1: THE TOASTS (Notification center)    || bro bubble messages, really?
            //=============================================//
            id: notifDisplay
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            property bool userReading: true

            MouseArea { // use MouseArea so we could have xtra sensivity (just need your mouse)
                anchors.fill: parent
                propagateComposedEvents: true
                hoverEnabled: true

                onEntered: { notifDisplay.userReading = true }

                onExited: { notifDisplay.userReading = false }

                onPressed: (mouse) => { mouse.accepted = false } // no accept mouse
                onReleased: (mouse) => { mouse.accepted = false }
                onClicked: (mouse) => { mouse.accepted = false }
                onDoubleClicked: (mouse) => { mouse.accepted = false }
            }

            PlasmaComponents.ScrollView {
                anchors.fill: parent
                clip: true
                contentWidth: availableWidth
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ListView {
                    id: notifListView
                    model: win11Notif
                    spacing: Kirigami.Units.gridUnit
                    Layout.fillHeight: true
                    Layout.fillWidth: true

                    displaced: Transition {
                        NumberAnimation { properties: "y"; duration: 250; easing.type: Easing.OutCubic }
                    }

                    add: Transition {
                        NumberAnimation { properties: "opacity"; duration: 200; from: 0; easing.type: Easing.OutExpo }
                    }

                    remove: Transition {
                        NumberAnimation { properties: "x"; duration: 200; to: 0; easing.type: Easing.OutExpo }
                        NumberAnimation { properties: "opacity"; duration: 200; to: 0; easing.type: Easing.OutExpo }
                    }

                    // smart scrolling so you don't get kicked to the top by the list view when refreshed
                    Connections {
                        target: win11Notifications

                        function onRowsInserted(parentIndex, first, last) {
                            if (!notifDisplay.userReading && !notifListView.atYBeginning) { // now i know more properties
                                notifListView.positionViewAtBeginning() // so we have (M)anims (3b1b) // no we didn't
                            }
                        }
                    }

                    // group notifications by appname
                    section.property: "applicationName"
                    section.criteria: ViewSection.FullString
                    section.delegate: Component {
                        Item {
                            width: ListView.view.width
                            height: Kirigami.Units.gridUnit * 2

                            PlasmaComponents.Label {
                                text: section
                                font.bold: true
                                opacity: 0.6
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Kirigami.Units.gridUnit
                            }
                        }
                    }

                    delegate: Rectangle {
                        id: delegateRoot
                        width: ListView.view.width
                        opacity: 0
                        scale: 1

                        property var imgURL: (model.urls && model.urls.length > 0) ? model.urls[0].toString() : ""

                        height: {
                            var shortHeight = 145
                            var thumbHeight = 375
                            var noExpandHeight =  (imgURL !== "" && imgURL !== undefined) ? thumbHeight : shortHeight
                            return Math.max(contents.implicitHeight + Kirigami.Units.largeSpacing * 2, noExpandHeight)
                        }

                        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.3)
                        radius: 4
                        border.color: Qt.alpha(Kirigami.Theme.alternateBackgroundColor, 0.5)

                        Component.onCompleted: {
                            opacity = Qt.binding(() => 1)
                        }

                        // animationsssss
                        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutExpo } }
                        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.InExpo } }
                        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.InExpo } }
                        Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutExpo } }

                        Timer {
                            id: delayDelete
                            interval: 200
                            onTriggered: {
                                win11Notifications.close(win11Notifications.index(index, 0))
                            }
                        }

                        MouseArea {
                            clip: true
                            anchors.fill: parent

                            hoverEnabled: true
                            preventStealing: true
                            propagateComposedEvents: true

                            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.InExpo } }

                            onPressed: {
                                delegateRoot.scale = 0.9
                            }
                            onClicked: {
                                if (root.model.hasDefaultAction) {
                                    win11Notif.invokeDefaultAction(win11Notif.index(model.index, 0), NotificationManager.Notifications.Close)
                                }
                                else try {
                                    win11Notif.invokeAction(win11Notif.index(model.index, 0), model.actionNames[1], NotificationManager.Notifications.Close)
                                } catch(e) {
                                    qtOpexExternal(model.index, model.urls)
                                }
                            }
                            onReleased: { delegateRoot.scale = 1.0 }
                            onCanceled: { delegateRoot.scale = 1.0 }

                            ColumnLayout {
                                id: contents
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.largeSpacing

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: spectacleThumb.visible ? 200 : 0
                                    radius: 4
                                    Image {
                                        id: pillarEcho // you get what I'm doing
                                        width: parent.width
                                        height: parent.height


                                        source: (imgURL !== "" && imgURL !== undefined) ? imgURL : "file:///home/itskhang/Pictures/neon.logo.png"
                                        visible: (imgURL !== "" && imgURL !== undefined)
                                        fillMode: Image.PreserveAspectCrop
                                    }

                                    FastBlur {
                                        source: pillarEcho
                                        anchors.fill: pillarEcho
                                        radius: 32
                                    }

                                    Image {
                                        width: parent.width
                                        height: parent.height
                                        id: spectacleThumb // mfer really used Spectacle for this
                                        source: (imgURL !== "" && imgURL !== undefined) ? imgURL : "file:///home/itskhang/Pictures/neon.logo.png"
                                        visible: (imgURL !== "" && imgURL !== undefined)
                                        fillMode: Image.PreserveAspectFit // you can see your thumbnails fully
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 12

                                    Kirigami.Icon {
                                        source: model.iconName || "notifications-symbolic"
                                        Layout.preferredWidth: Kirigami.Units.iconSizes.large
                                        Layout.preferredHeight: width
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    ColumnLayout {
                                        spacing: 2
                                        clip: true

                                        PlasmaComponents.Label {
                                            text: model.summary
                                            font.bold: true
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                        PlasmaComponents.Label {
                                            id: notifContents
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
                                            maximumLineCount: toolButtons.expandDelegate ? 2763 : 3
                                            Layout.fillWidth: true
                                        }
                                    }
                                    ColumnLayout {
                                        id: toolButtons
                                        Layout.fillHeight: true
                                        property bool expandDelegate: false
                                        PlasmaComponents.ToolButton {
                                            icon.name: "window-close"
                                            Layout.alignment: Qt.AlignTop
                                            onClicked: {
                                                if (typeof win11Notif !== "undefined") { // no nullify
                                                    delegateRoot.opacity = 0
                                                    delegateRoot.x += delegateRoot.width + Kirigami.Units.gridUnit
                                                    delayDelete.start()
                                                }
                                            }
                                        }
                                        PlasmaComponents.ToolButton {
                                            Layout.alignment: Qt.AlignBottom
                                            icon.name: toolButtons.expandDelegate ? "arrow-up-symbolic" : "arrow-down-symbolic"
                                            visible: notifContents.truncated ? true : toolButtons.expandDelegate // this is more readable
                                            onClicked: toolButtons.expandDelegate = !toolButtons.expandDelegate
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
                                    id: buttonRow // come on ids so no not defined errors?
                                    Layout.fillWidth: true
                                    visible: model.actionNames.length > 0

                                    property var delegateModels: model // had to pass the models in

                                    Repeater {
                                        model: buttonRow.delegateModels.actionNames
                                        delegate: PlasmaComponents.Button {
                                            Layout.fillWidth: true
                                            text: buttonRow.delegateModels.actionLabels[index]
                                            onClicked: {
                                                let action = buttonRow.delegateModels.actionNames[index];
                                                let behavior = buttonRow.delegateModels.resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close;
                                                win11Notif.invokeAction(win11Notif.index(buttonRow.delegateModels.index, 0), action, behavior)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            PlasmaComponents.Label {
                anchors.centerIn: parent
                text: i18n("No new notifications")
                opacity: (notifListView.count === 0) ? 0.5 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 100
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }

        //====================\\
        // No more part 1!    ||
        //====================//

        Kirigami.Separator { // for your visiblity
            Layout.fillWidth: true
            opacity: 0.3
        }

        //===========================================\\
        // PART 2: QUICK CONTROLS (Action center)    ||
        //===========================================//

        property string quickpage: "main"
        property string bufferpage: ""

        Item { // gotta do item for overlaying menus...
            id: quickpages
            Layout.fillWidth: true
            implicitHeight: Math.max(quickControls.implicitHeight * 1.5, 240)

            // this shi too complex, i am adding bluetooth page in the future so need a function to switch page
            function switchPageto(page) {
                if (mainLayout.quickpage === mainLayout.bufferpage) return;
                mainLayout.bufferpage = page;
                mainLayout.quickpage = "";
            }

            NetworkPg {
                id: networkPage
                mainLayout: mainLayout
                network: network
                quickpages: quickpages
                visible: opacity > 0
                opacity: mainLayout.quickpage === "wifi" ? 1 : 0
                height: parent.height
                width: parent.width
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.Linear; onRunningChanged: if (!running && quickControls.opacity === 0 && mainLayout.bufferpage !== "") { mainLayout.quickpage = mainLayout.bufferpage; mainLayout.bufferpage = "" } } }
                x: mainLayout.quickpage === "wifi" ? 0 : fullPopup.width
                Behavior on x {
                    NumberAnimation {
                        duration: mainLayout.quickpage === "wifi" ? 150 : 0
                        easing.type: Easing.InExpo
                    }
                }
            }

            VolumePage {
                id: volumePage
                mainLayout: mainLayout
                network: network
                quickpages: quickpages
                visible: opacity > 0
                opacity: mainLayout.quickpage === "sound" ? 1 : 0
                height: parent.height
                width: parent.width
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.Linear; onRunningChanged: if (!running && quickControls.opacity === 0 && mainLayout.bufferpage !== "") { mainLayout.quickpage = mainLayout.bufferpage; mainLayout.bufferpage = "" } } }
                x: mainLayout.quickpage === "sound" ? 0 : fullPopup.width
                Behavior on x {
                    NumberAnimation {
                        duration: mainLayout.quickpage === "sound" ? 150 : 0
                        easing.type: Easing.InExpo
                    }
                }
            }

            ColumnLayout {
                id: quickControls
                visible: opacity > 0
                opacity: mainLayout.quickpage === "main" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.Linear; onRunningChanged: if (!running && quickControls.opacity === 0 && mainLayout.bufferpage !== "") { mainLayout.quickpage = mainLayout.bufferpage; mainLayout.bufferpage = "" } } }
                x: mainLayout.quickpage === "main" ? 0 : -fullPopup.width
                height: parent.height
                width: parent.width
                Behavior on x {
                    NumberAnimation {
                        duration: mainLayout.quickpage === "main" ? 150 : 0
                        easing.type: Easing.InExpo
                    }
                }
                property int brightness: 5000 //default
                property int volume: 50
                property bool mute: false
                property var wifilist: []
                property var wifimorestate: []
                property var wifistat: []
                property bool wifi: true

                Component.onCompleted: {
                    controller.getbright()
                    controller.getvol()
                    /*
                    for (var prop in networkHandler) {
                        try {
                            // In ra tên thuộc tính và giá trị hiện tại của nó
                            console.log(prop + " : " + networkHandler[prop]);
                        } catch(e) {
                            // Đề phòng một số thuộc tính chỉ đọc hoặc lỗi khi truy cập trực tiếp
                            console.log(prop + " : [Không thể đọc]");
                        }
                    }
                    for (var prop in netStatus) {
                        try {
                            console.log("Thuộc tính: " + prop + " = " + netStatus[prop]);
                        } catch(e) {}
                    }
                    */
                }

                PlasmaNM.Handler {
                    id: networkHandler
                }

                PlasmaNM.NetworkStatus {
                    id: netStatus
                }

                Plasma5Support.DataSource {
                    id: controller
                    engine: "executable"
                    // this is a hell of functions, it's literally nmcli stuff

                    function setbright(int) { // 1st time using vars like this to make code more readable
                        connectSource("qdbus org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.setBrightness " + int)
                    }
                    function setvol(int) {
                        connectSource("pactl set-sink-volume @DEFAULT_SINK@ " + int + "%")
                    }
                    function setmute(bool) {
                        connectSource("pactl set-sink-mute @DEFAULT_SINK@ " + bool)
                    }
                    function getbright() {
                        connectSource("qdbus org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement/Actions/BrightnessControl org.kde.Solid.PowerManagement.Actions.BrightnessControl.brightness")
                    }
                    function getvol() {
                        connectSource("pactl get-sink-volume @DEFAULT_SINK@")
                        connectSource("pactl get-sink-mute @DEFAULT_SINK@")
                    }
                    function refreshwifi() {
                        connectSource("nmcli device wifi rescan")
                    }
                    /*
                    function setwifionoff(bool) {
                        let status = bool ? "on" : "off"
                        connectSource("nmcli radio wifi " + status)
                    }
                    function connectwifi(bssid, pass, secureisbool) {
                        let rawconnectcmd = "nmcli device wifi connect " + bssid
                        let executecmd = secureisbool ? rawconnectcmd + ' password "' + pass + '"' : rawconnectcmd
                        connectSource(executecmd)
                    }
                    function disconnectwifi(ssidistring) {
                        connectSource("nmcli connection down id " + ssidistring)
                    }
                    function getwifistat() {
                        let wifilist = `nmcli -g SSID,BSSID,SIGNAL,SECURITY device wifi list | awk '{gsub(/\\\\:/,"\\1"); split($0,a,":"); if(a[3]~/^[0-9]+$/){gsub("\\1",":",a[1]); gsub("\\1",":",a[2]); gsub(/"/,"\\\\\\"",a[1]); s=s (s?",":"") "{\\"ssid\\":\\""a[1]"\\",\\"bssid\\":\\""a[2]"\\",\\"signal\\":"a[3]",\\"security\\":\\""a[4]"\\"}"}} END{print "["s"]"}'`;

                        // holy raw?? +1 knowledge

                        let wifistat = "LANG=C LC_ALL=C nmcli -t -f ACTIVE,SSID,BSSID,SIGNAL,SECURITY device wifi list | sed 's/\\\\:/:/g' | awk -F ':' '$1==" + '"yes"{bssid=$3":"$4":"$5":"$6":"$7":"$8; print "{\\\"ssid\\\":\\\""$2"\\\",\\\"bssid\\\":\\\""bssid"\\\",\\\"signal\\\":"$9",\\\"security\\\":\\\""$10"\\\"}"}' + "'"

                        let bashedstatus = "bash << 'EOF'\n" + wifistat + "\nEOF";

                        let moreState = `LC_ALL=C nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status`;

                        //console.log(wifilist, "\n", bashedstatus)

                        connectSource(wifilist);
                        connectSource(bashedstatus);
                        connectSource(moreState)
                    }
                    function getwifionoff() {
                        connectSource("nmcli radio wifi")
                    }
                    function getPrimaryConnection(rawOutput) {
                        let lines = rawOutput.trim().split("\n");
                        let devices = lines.map(line => {
                            // nmcli -t escape dấu ':' thành '\:', ta đổi tạm để split chính xác
                            let parts = line.replace(/\\:/g, "##").split(":");
                            return {
                                device: parts[0].replace(/##/g, ":"),
                                type: parts[1].replace(/##/g, ":"),
                                state: parts[2].replace(/##/g, ":"),
                                connection: (parts[3] || "").replace(/##/g, ":")
                            };
                        });

                        if (!devices || devices.length === 0) return null;

                        // Hàm tính điểm ưu tiên cho từng thiết bị
                        function getScore(dev) {
                            let score = 0;

                            // 1. Chấm điểm theo trạng thái (Lưu ý: dùng === "connected" để không nhầm với "disconnected")
                            if (dev.state === "connected") {
                                score += 30;
                            } else if (dev.state.startsWith("connecting")) {
                                score += 20; // Bao gồm cả getting IP, need authentication...
                            } else if (dev.state === "disconnected") {
                                score += 5;  // Card mạng đang bật nhưng chưa nối
                            }

                            // 2. Cộng thêm điểm theo loại thiết bị (Ethernet > Wi-Fi > BT)
                            if (dev.type === "ethernet") score += 3;
                            else if (dev.type === "wifi") score += 2;
                            else if (dev.type === "bt") score += 1;

                            return score;
                        }

                        // Sắp xếp giảm dần theo điểm và lấy phần tử đầu tiên (ưu ái nhất)
                        devices.sort((a, b) => getScore(b) - getScore(a));
                        return devices[0];
                    }
                    */
                    onNewData: (sourceName, data) => {
                        if (sourceName.endsWith(".brightness")) {
                            quickControls.brightness = parseInt(data["stdout"], 10)
                            if (!volSlider.pressed) brightSlider.value = quickControls.brightness
                        }
                        else if (sourceName.includes("get-sink-volume")) {
                            let match = data["stdout"].match(/(\d+)%/);
                            if (match && match[1]) {
                                quickControls.volume = parseInt(match[1], 10);
                                if (!volSlider.pressed) volSlider.value = quickControls.volume;
                            }
                        }
                        else if (sourceName.includes("get-sink-mute")) {
                            quickControls.mute = data["stdout"].includes("yes")
                        }
                        else if (sourceName.startsWith("nmcli -g SSID,BSSID,SIGNAL,SECURITY device wifi list")) {
                            try {
                                quickControls.wifilist = JSON.parse(data["stdout"])
                                fullPopup.updateWeeFeelist(quickControls.wifilist)
                            } catch (e) {
                                console.log("Is this not a list?", e, "\n" + data["stdout"]) }
                        }
                        else if (sourceName.includes('"yes"{bssid=$3":"$4":"$5":"$6":"$7":"$8; print "{\\\"ssid\\\":\\\""$2"\\\",\\\"bssid\\\":\\\""bssid"\\\",\\\"signal\\\":"$9",\\\"security\\\":\\\""$10"\\\"}"}')) {
                            quickControls.wifistat = (data["stdout"] === "") ? JSON.parse('{"ssid":"","bssid":"","signal":0,"security":""}') : JSON.parse(data["stdout"])
                        }
                        else if (sourceName.includes('LC_ALL=C nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status')) {
                            quickControls.wifimorestate = getPrimaryConnection(data["stdout"])
                        }
                        else if (sourceName === "nmcli radio wifi") quickControls.wifi = data["stdout"].includes("enabled")
                        else if (sourceName === "nmcli device wifi rescan" || sourceName.includes("nmcli connection down id") || sourceName.includes("nmcli device wifi connect")) controller.getwifistat()
                        //console.log(networkHandler)
                        disconnectSource(sourceName)
                    }
                }

                Timer {
                    interval: 2000
                    running: true
                    repeat: true
                    onTriggered: {
                        controller.getbright()
                        controller.getvol()
                        //controller.getwifionoff()
                    }
                }

                /*
                Timer {
                    interval: 10000
                    running: quickControls.wifi
                    repeat: true
                    onTriggered: {
                        controller.getwifistat()
                    }
                    onRunningChanged: {
                        if (networkPage.userPasstyping) return
                        else if (running) controller.getwifistat()
                        else quickControls.wifistat = { "ssid": "", "bssid": "", "signal": 0, "security": "" }
                    }
                }*/
                PlasmaComponents.Label {
                    text: i18n("Quick Controls")
                    font.bold: true
                    font.pixelSize: Kirigami.Theme.defaultFont.pointSize * 1.5
                }

                RowLayout {
                    Kirigami.Icon {
                        source: (brightSlider.value >= 50) ? "brightness-high-symbolic" : "brightness-low-symbolic"
                        width: 16
                        height: width
                    }
                    PlasmaComponents.Label {
                        text: brightSlider.value / 100 + "%"
                        Layout.preferredWidth: Kirigami.Theme.defaultFont.pointSize * 4
                        font.pixelSize: 14
                    }
                    PlasmaComponents.Slider {
                        id: brightSlider
                        Layout.fillWidth: true
                        from: 0
                        to: 10000 // dbus says 10000 so I'll set 10000
                        stepSize: 100
                        onMoved: controller.setbright(value)
                    }
                }
                
                RowLayout {
                    id: volumeControl
                    function getVolumeIcon() { // feeling camelCase
                        if (quickControls.mute) return "audio-volume-muted-symbolic"
                            if (volSlider.value >= 66) return "audio-volume-high-symbolic"
                                if (volSlider.value >= 33) return "audio-volume-medium-symbolic"
                                    if (volSlider.value >= 0) return "audio-volume-low-symbolic"
                                        return "audio-volume-muted-symbolic"
                    }
                    PlasmaComponents.ToolButton {
                        checkable: true
                        checked: quickControls.mute
                        icon.name: volumeicon
                        PlasmaComponents.ToolTip {
                            text: i18n("Mute")
                        }
                        onToggled: controller.setmute(checked)
                    }
                    PlasmaComponents.Label {
                        text: volSlider.value + "%"
                        Layout.preferredWidth: Kirigami.Theme.defaultFont.pointSize * 4
                        font.pixelSize: 14
                    }
                    PlasmaComponents.Slider {
                        id: volSlider
                        Layout.fillWidth: true
                        from: 0
                        to: 100 // dbus says 10000 so I'll set 10000
                        stepSize: 1
                        onMoved: controller.setvol(value)
                    }
                    PlasmaComponents.ToolButton {
                        icon.name: "arrow-right-symbolic"
                        onClicked: quickpages.switchPageto("sound")
                    }
                }

                ColumnLayout {
                    id: wifistuff

                    function getNetworkIcon() {
                        // 1. Không tìm thấy card mạng nào
                        let primary = quickControls.wifimorestate
                        let signalStrength = quickControls.wifistat.signal
                        console.log(primary)
                        if (!primary) return "network-offline";

                        let type = primary.type;
                        let state = primary.state;

                        // 2. Đang trong quá trình kết nối (Getting IP, Authorization required...)
                        if (state.startsWith("connecting")) {
                            if (type === "ethernet") return "network-wired-acquiring";
                            if (type === "wifi") return "network-wireless-acquiring";
                            if (type === "bt") return "network-bluetooth-acquiring";
                        }

                        // 3. Đã kết nối thành công
                        if (state === "connected") {
                            if (type === "ethernet") {
                                return "network-wired-activated"; // Hoặc "network-wired"
                            }
                            if (type === "bt") {
                                return "network-bluetooth-activated"; // Hoặc "network-bluetooth"
                            }
                            if (type === "wifi") {
                                // Chia 5 nấc sóng chuẩn của KDE Plasma
                                if (signalStrength >= 80) return "network-wireless-connected-100";
                                if (signalStrength >= 60) return "network-wireless-connected-75";
                                if (signalStrength >= 40) return "network-wireless-connected-50";
                                if (signalStrength >= 20) return "network-wireless-connected-25";
                                return "network-wireless-connected-00";
                            }
                        }

                        // 4. Đã ngắt kết nối hoặc không khả dụng (Mất mạng)
                        if (type === "ethernet") return "network-wired-unavailable";
                        if (type === "wifi") return "network-wireless-disconnected";
                        if (type === "bt") return "network-bluetooth-unavailable";

                        return "network-offline";
                    }

                    Rectangle {
                        radius: 4
                        width: 80
                        height: 40
                        Layout.alignment: Qt.AlignHCenter
                        color: quickControls.wifi ? Kirigami.Theme.hoverColor : Kirigami.Theme.alternateBackgroundColor

                        RowLayout {
                            spacing: 0
                            anchors.fill: parent
                            MouseArea {
                                id: wifiswitch
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                hoverEnabled: true
                                onClicked: controller.setwifionoff(!quickControls.wifi)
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
                                    topRightRadius: 0
                                    bottomLeftRadius: 4
                                    bottomRightRadius: 0
                                    anchors.fill: parent
                                    color: Kirigami.Theme.highlightedTextColor
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                }
                                Kirigami.Icon {
                                    id: wifiswitchicon
                                    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutExpo } }
                                    anchors.centerIn: parent
                                    width: Kirigami.Units.iconSizes.smallMedium
                                    height: width
                                    source: network.activeConnectionIcon
                                }
                            }
                            Rectangle {
                                width: 1
                                Layout.fillHeight: true
                                color: Qt.rgba(255,255,255,0.2)
                            }
                            MouseArea {
                                id: wifilistbutton
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                hoverEnabled: true
                                onClicked: quickpages.switchPageto("wifi")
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
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                }
                                Kirigami.Icon {
                                    id: wifilisticon
                                    anchors.centerIn: parent
                                    Behavior on scale { NumberAnimation { duration: 800; easing.type: Easing.OutExpo } }
                                    width: Kirigami.Units.iconSizes.smallMedium
                                    height: width
                                    source: "arrow-right-symbolic"
                                }
                            }
                        }
                    }
                    PlasmaComponents.Label {
                        text: Funcs.getNetworkConnectionName(network, isAirplane)
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight

                        property alias network: network

                        readonly property bool administrativelyEnabled: !PlasmaNM.Configuration.airplaneModeEnabled && network.availableDevices.wirelessDeviceAvailable && network.enabledConnections.wirelessHwEnabled

                        readonly property bool administrativelyWiredEnabled:
                                    !PlasmaNM.Configuration.airplaneModeEnabled
                                    && network.availableDevices.modemDeviceAvailable
                                    && network.enabledConnections.wwanHwEnabled

                        readonly property bool wifiCheckChecked: administrativelyEnabled && network.enabledConnections.wirelessEnabled
                        readonly property bool wifiCheckVisible: network.availableDevices.wirelessDeviceAvailable

                        readonly property bool airplaneCheckchecked: PlasmaNM.Configuration.airplaneModeEnabled
                        readonly property bool airplaneCheckVisible: network.availableDevices.modemDeviceAvailable || network.availableDevices.wirelessDeviceAvailable

                        readonly property bool wiredCheckchecked: administrativelyWiredEnabled && network.enabledConnections.wwanEnabled
                        readonly property bool wiredCheckVisible: network.availableDevices.modemDeviceAvailable

                        readonly property var isWifi: wifiCheckChecked && wifiCheckVisible
                        readonly property var isAirplane: airplaneCheckchecked && airplaneCheckVisible
                        readonly property var isWired: wiredCheckchecked && wiredCheckVisible
                    }
                }
            }
        }
    }
}
