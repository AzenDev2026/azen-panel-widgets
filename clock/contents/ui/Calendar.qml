/*
    Azen Clock — 月历视图
    SPDX-License-Identifier: MIT
*/

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

ColumnLayout {
    id: cal
    spacing: Kirigami.Units.smallSpacing

    /// 今天（外部传入，按天变化）
    property date today: new Date()

    /// 当前翻到的月份（用年 + 月两个整数存储，避免 Date 对象比较问题）
    property int anchorYear: today.getFullYear()
    property int anchorMonth: today.getMonth()

    /// 42 个格子：{ day, inMonth, isToday }
    property var days: []

    readonly property var weekNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    function shiftMonth(delta) {
        const d = new Date(anchorYear, anchorMonth + delta, 1)
        anchorYear = d.getFullYear()
        anchorMonth = d.getMonth()
    }

    function resetToToday() {
        anchorYear = today.getFullYear()
        anchorMonth = today.getMonth()
    }

    function rebuild() {
        const first = new Date(anchorYear, anchorMonth, 1)
        const offset = (first.getDay() + 6) % 7 // 周一 = 0
        const start = new Date(anchorYear, anchorMonth, 1 - offset)
        const out = []
        for (let i = 0; i < 42; ++i) {
            const d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i)
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === anchorMonth,
                isToday: d.getFullYear() === today.getFullYear()
                         && d.getMonth() === today.getMonth()
                         && d.getDate() === today.getDate()
            })
        }
        days = out
    }

    Component.onCompleted: rebuild()
    onAnchorYearChanged: rebuild()
    onAnchorMonthChanged: rebuild()
    onTodayChanged: rebuild()

    // ---------- 月份标题 + 翻页 ----------
    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PC3.ToolButton {
            icon.name: "arrow-left"
            display: PC3.AbstractButton.IconOnly
            text: "Previous month"
            onClicked: cal.shiftMonth(-1)
        }

        PC3.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(new Date(cal.anchorYear, cal.anchorMonth, 1), "MMMM yyyy")
            font.weight: Font.DemiBold
        }

        PC3.ToolButton {
            icon.name: "arrow-right"
            display: PC3.AbstractButton.IconOnly
            text: "Next month"
            onClicked: cal.shiftMonth(1)
        }
    }

    // ---------- 星期表头 ----------
    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 0
        rowSpacing: 0

        Repeater {
            model: cal.weekNames
            delegate: Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 1.4

                PC3.Label {
                    anchors.centerIn: parent
                    text: modelData
                    opacity: 0.6
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }
        }
    }

    // ---------- 日期格子 ----------
    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 0
        rowSpacing: 0

        Repeater {
            model: cal.days
            delegate: Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 1.9

                Rectangle {
                    anchors.centerIn: parent
                    width: Kirigami.Units.gridUnit * 1.75
                    height: width
                    radius: width / 2
                    color: modelData.isToday ? Kirigami.Theme.highlightColor : "transparent"

                    PC3.Label {
                        anchors.centerIn: parent
                        text: modelData.day
                        font.bold: modelData.isToday
                        color: modelData.isToday
                               ? Kirigami.Theme.highlightedTextColor
                               : Qt.rgba(Kirigami.Theme.textColor.r,
                                         Kirigami.Theme.textColor.g,
                                         Kirigami.Theme.textColor.b,
                                         modelData.inMonth ? 1.0 : 0.32)
                    }
                }
            }
        }
    }

    // ---------- 底部：回到今天 ----------
    RowLayout {
        Layout.fillWidth: true

        Item {
            Layout.fillWidth: true
        }

        PC3.ToolButton {
            text: "Today"
            display: PC3.AbstractButton.TextBesideIcon
            icon.name: "go-home"
            enabled: cal.anchorYear !== cal.today.getFullYear()
                     || cal.anchorMonth !== cal.today.getMonth()
            onClicked: cal.resetToToday()
        }
    }
}
