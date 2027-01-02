import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

QtObject {
    id: manager
    property var toastList: []
    property int toastHeight: 120
    readonly property int spacing: Kirigami.Units.smallSpacing
    property var panelHeight: 52
    property real screenGeometry: 1920
    property var bottomPanel: true

    function throwAllToasts() { // throw all into tras- no no, into the expanded popup
        // mkcopy for reliability
        toastList.slice().forEach((toast) => {
            console.log("throwtoast")
            if (toast && typeof toast.destroyme === "function") {
                toast.destroyme();
            }
        });
    }

    function regToast(toast) {
        toastList.push(toast);
        updateToast();
    }

    function throwToast(toastId) {
        for (let i = 0; i < toastList.length; ++i) {
            let toast = toastList[i];
            console.log(toast.notifIndex, toastId)
            if (toast && toast.notifIndex === toastId) {
                toast.destroyme();
                break; // Mỗi ID là duy nhất nên tìm thấy là dừng vòng lặp luôn
            }
        }
    }

    function unregToast(toast) {
        var index = toastList.indexOf(toast); // get index
        if (index !== -1) {
            toastList.splice(index, 1); // remove index
            updateToast();
        }
    }

    function updateToast() {
        // stack (top2bottom - for top taskbars)
        var spacing = Kirigami.Units.gridUnit
        var screenAvail = plasmoid.containment.availableScreenRect
        var screenGeom = plasmoid.containment.screenGeometry
        var screen = Qt.rect(screenAvail.x + screenGeom.x, screenAvail.y + screenGeom.y, screenAvail.width, screenAvail.height);

        if (bottomPanel) {
            var stackY = screen.y + screen.height - panelHeight;
            for (var i = 0; i < toastList.length; i++) {
                var toast = toastList[i];
                stackY -= toast.height;
                toast.targetY = stackY;
                stackY -= spacing;
            }
        } else {
            var stackY = screen.y + panelHeight;
            for (var i = 0; i < toastList.length; i++) {
                var toast = toastList[i];
                toast.targetY = stackY;
                stackY += toast.height + spacing;
            }
        }
    }
}
