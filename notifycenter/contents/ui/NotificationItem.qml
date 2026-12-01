/*
    Azen Notification Center — 单条通知卡片
    SPDX-License-Identifier: MIT
*/

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Rectangle {
    id: card

    property string appName: ""
    property string summary: ""
    property string body: ""
    property string iconName: "notifications"
    property string timeText: ""
    property bool expired: false

    signal activated()
    signal dismissed()

    implicitHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 1.4
    radius: 8
    opacity: expired ? 0.62 : 1.0
    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                   Kirigami.Theme.textColor.b, 0.05)
    border.width: 1
    border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                          Kirigami.Theme.textColor.b, 0.10)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: card.activated()
    }

    RowLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.rightMargin: Kirigami.Units.smallSpacing
        anchors.topMargin: Kirigami.Units.largeSpacing * 0.6
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            source: card.iconName
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: implicitWidth
            Layout.alignment: Qt.AlignTop
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PC3.Label {
                    Layout.fillWidth: true
                    text: card.appName
                    elide: Text.ElideRight
                    opacity: 0.7
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }

                PC3.Label {
                    text: card.timeText
                    opacity: 0.55
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
            }

            PC3.Label {
                Layout.fillWidth: true
                text: card.summary
                font.bold: true
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            PC3.Label {
                Layout.fillWidth: true
                visible: card.body.length > 0
                text: card.body
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
                opacity: 0.8
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }

        PC3.ToolButton {
            icon.name: "window-close"
            text: "Close"
            display: PC3.AbstractButton.IconOnly
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: implicitWidth
            Layout.alignment: Qt.AlignTop
            onClicked: card.dismissed()

            PC3.ToolTip.visible: hovered
            PC3.ToolTip.text: "Dismiss this notification"
        }
    }
}
