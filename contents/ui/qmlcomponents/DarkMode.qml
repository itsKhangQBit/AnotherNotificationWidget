import QtQuick

import "../funcs.js" as Funcs
import "../colorType.js" as ColorType

import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

MenuButton {
    property var quickmenus: ""
    quickpages: quickmenus
    name: i18n("Dark mode")
    icon: "weather-clear-night-symbolic"
    page: "bluetooth"
    activation: isDarkTheme
    moreActions: false
    quickfunc: () => {
        var colorSchemeName = isDarkTheme ? generalLightTheme : generalDarkTheme
        executable.swapColorScheme(`${command}"${colorSchemeName}"`);
        isDarkTheme = !isDarkTheme
    }

    property bool preferChangeGlobalTheme: false
    property string generalLightTheme: "BreezeLight"
    property string generalDarkTheme: "BreezeDark"

    property bool isDarkTheme: ColorType.isDark(Kirigami.Theme.backgroundColor)
    property string command: root.preferChangeGlobalTheme ? 
    "plasma-apply-lookandfeel -a " : 
    "plasma-apply-colorscheme "

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: { 
            disconnectSource(sourceName)
        }
        
        function exec(cmd) {
            connectSource(cmd)
        }

        function swapColorScheme(what) {
            exec(what)
        }
    }
}