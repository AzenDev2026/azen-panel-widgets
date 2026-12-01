/*
    Azen Clock — 配置页清单
    SPDX-License-Identifier: MIT
*/

import QtQuick
import org.kde.plasma.configuration 2.0

ConfigModel {
    ConfigCategory {
        name: "Appearance"
        icon: "preferences-desktop-theme"
        source: "configGeneral.qml"
    }
}
