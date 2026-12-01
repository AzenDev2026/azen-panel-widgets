/*
    Azen Clock — 可左/中/右对齐的 Plasma 面板数字时钟
    Copyright (C) 2026 AzenDev2026
    SPDX-License-Identifier: MIT

    和系统自带的数字时钟相比，唯一的行为区别是：
    时间和日期两行文字按配置贴向左边 / 中间 / 右边，
    靠右时就是 Windows 10 任务栏右下角那种右对齐的排列。
*/

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock

PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation

    // 面板格子的宽度/高度：先用一个保守值，紧凑显示量出真实文字尺寸后再顶上
    property real naturalWidth: Kirigami.Units.gridUnit * 4
    property real naturalHeight: Kirigami.Units.gridUnit * 2

    Layout.preferredWidth: naturalWidth
    Layout.minimumWidth: naturalWidth
    Layout.preferredHeight: naturalHeight

    // ==================== 配置 ====================
    readonly property int alignMode: Plasmoid.configuration.alignment
    readonly property int textAlign: alignMode === 0 ? Text.AlignLeft
                                   : alignMode === 1 ? Text.AlignHCenter
                                   : Text.AlignRight
    readonly property bool showDate: Plasmoid.configuration.showDate
    readonly property string timeFormat: Plasmoid.configuration.timeFormat || "HH:mm"
    readonly property string dateFormat: Plasmoid.configuration.dateFormat || "ddd d MMM"
    readonly property string fontFamily: Plasmoid.configuration.fontFamily || ""
    readonly property int fontSize: Plasmoid.configuration.fontSize
    readonly property int fontWeight: Plasmoid.configuration.fontWeight

    // ==================== 时间源 ====================
    PlasmaClock.Clock {
        id: clock
        trackSeconds: /[sS]/.test(root.timeFormat)
    }

    // 只跟到“天”的今天，避免日历每秒重建
    property date today: new Date(clock.dateTime.getFullYear(),
                                  clock.dateTime.getMonth(),
                                  clock.dateTime.getDate())

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.syncToday()
    }

    function syncToday() {
        const d = clock.dateTime
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate())
        if (t.getTime() !== root.today.getTime())
            root.today = t
    }

    // ==================== 面板上的紧凑显示 ====================
    compactRepresentation: MouseArea {
        id: compact

        // 内容宽度直接由两行文字“自然宽度”算出来，避免和 Column 的
        // implicitWidth 形成绑定环——否则面板只会给一个正方形格子，
        // 文字就会被裁掉一截。
        readonly property real contentWidth: Math.max(timeLabel.implicitWidth,
                                                      root.showDate ? dateLabel.implicitWidth : 0)
        readonly property real contentHeight: timeLabel.implicitHeight
                                               + (root.showDate ? dateLabel.implicitHeight : 0)

        hoverEnabled: true
        implicitWidth: contentWidth + Kirigami.Units.smallSpacing * 2
        implicitHeight: contentHeight

        onClicked: root.expanded = !root.expanded

        onImplicitWidthChanged: root.naturalWidth = implicitWidth
        onImplicitHeightChanged: root.naturalHeight = implicitHeight
        Component.onCompleted: {
            root.naturalWidth = implicitWidth
            root.naturalHeight = implicitHeight
        }

        Column {
            id: clockColumn
            anchors.centerIn: parent
            width: compact.contentWidth
            spacing: 0

            Text {
                id: timeLabel
                width: clockColumn.width
                text: Qt.formatTime(clock.dateTime, root.timeFormat)
                horizontalAlignment: root.textAlign
                color: Kirigami.Theme.textColor
                font.family: root.fontFamily
                font.pointSize: root.fontSize
                font.weight: root.fontWeight
                renderType: Text.NativeRendering
                // 收紧行框，避免时间和日期之间空出一大截
                lineHeight: 0.8
                lineHeightMode: Text.ProportionalHeight
            }

            Text {
                id: dateLabel
                width: clockColumn.width
                visible: root.showDate
                text: Qt.formatDate(clock.dateTime, root.dateFormat)
                horizontalAlignment: root.textAlign
                color: Kirigami.Theme.textColor
                opacity: 0.75
                font.family: root.fontFamily
                font.pointSize: Math.max(root.fontSize - 2, 6)
                font.weight: root.fontWeight
                renderType: Text.NativeRendering
                lineHeight: 0.8
                lineHeightMode: Text.ProportionalHeight
            }
        }
    }

    // ==================== 弹出层：大时间 + 月历 ====================
    fullRepresentation: PlasmaExtras.Representation {
        id: popup
        Layout.preferredWidth: Kirigami.Units.gridUnit * 19
        Layout.preferredHeight: Kirigami.Units.gridUnit * 21
        collapseMarginsHint: true

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                PC3.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatTime(clock.dateTime, root.timeFormat)
                    font.family: root.fontFamily
                    font.pointSize: Math.max(root.fontSize + 8, 22)
                    font.weight: root.fontWeight
                }

                PC3.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDate(clock.dateTime, "dddd, d MMMM yyyy")
                    opacity: 0.65
                    font.family: root.fontFamily
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            Calendar {
                id: calendarView
                Layout.fillWidth: true
                today: root.today
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }
}
