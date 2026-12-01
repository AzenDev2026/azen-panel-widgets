/*
    Azen Clock — settings page
    SPDX-License-Identifier: MIT
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    readonly property var now: new Date()

    // ---------- Alignment ----------
    QQC2.ComboBox {
        Kirigami.FormData.label: "Text alignment:"
        model: ["Left", "Center", "Right (Windows 10 style)"]
        currentIndex: plasmoid.configuration.alignment
        onActivated: plasmoid.configuration.alignment = currentIndex
    }

    // ---------- Date ----------
    QQC2.CheckBox {
        Kirigami.FormData.label: "Date:"
        text: "Show date"
        checked: plasmoid.configuration.showDate
        onToggled: plasmoid.configuration.showDate = checked
    }

    QQC2.TextField {
        Kirigami.FormData.label: "Date format:"
        text: plasmoid.configuration.dateFormat
        placeholderText: "ddd d MMM"
        enabled: plasmoid.configuration.showDate
        onTextEdited: plasmoid.configuration.dateFormat = text
        QQC2.ToolTip.text: "Qt date format: dd = day, MMM = month, ddd = weekday, yyyy = year"
        QQC2.ToolTip.visible: hovered
    }

    // ---------- Time ----------
    QQC2.TextField {
        Kirigami.FormData.label: "Time format:"
        text: plasmoid.configuration.timeFormat
        placeholderText: "HH:mm"
        onTextEdited: plasmoid.configuration.timeFormat = text
        QQC2.ToolTip.text: "Qt time format: HH = 24-hour, hh = 12-hour, mm = minutes, ss = seconds, AP = AM/PM"
        QQC2.ToolTip.visible: hovered
    }

    QQC2.Label {
        Layout.fillWidth: true
        text: "Preview: " + Qt.formatTime(page.now, plasmoid.configuration.timeFormat)
              + "  " + Qt.formatDate(page.now, plasmoid.configuration.dateFormat)
        opacity: 0.7
        wrapMode: Text.Wrap
    }

    Kirigami.Separator {
        Kirigami.FormData.isSection: true
    }

    // ---------- Font ----------
    QQC2.SpinBox {
        Kirigami.FormData.label: "Font size:"
        from: 6
        to: 32
        value: plasmoid.configuration.fontSize
        onValueModified: plasmoid.configuration.fontSize = value
    }

    QQC2.ComboBox {
        id: weightBox
        Kirigami.FormData.label: "Weight:"
        model: ["Light", "Regular", "Medium", "Semi-bold", "Bold"]
        readonly property var weights: [300, 400, 500, 600, 700]
        currentIndex: Math.max(0, weights.indexOf(plasmoid.configuration.fontWeight))
        onActivated: plasmoid.configuration.fontWeight = weights[currentIndex]
    }

    QQC2.TextField {
        Kirigami.FormData.label: "Font:"
        text: plasmoid.configuration.fontFamily
        placeholderText: "Empty = system default"
        onTextEdited: plasmoid.configuration.fontFamily = text
    }
}
