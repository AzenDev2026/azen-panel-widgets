/*
    Azen Notification Center — Windows 11 风格通知中心
    Copyright (C) 2026 AzenDev2026
    SPDX-License-Identifier: MIT

    面板上是一个带未读角标的铃铛，点开是一块竖向的面板：
      · 上面：通知历史（应用名 / 标题 / 正文 / 时间，可点开可关闭）
      · 下面：两张快捷卡片
          - NVazen 更新：一键跑 nvazen_update --check，显示结果
          - KDE 动态：抓 Planet KDE 的最新文章，点开浏览器
*/

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager

PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation

    // ==================== 通知数据 ====================
    NotificationManager.Notifications {
        id: notifModel
        limit: 40
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: true
        sortMode: NotificationManager.Notifications.SortByTypeAndUrgency
        sortOrder: Qt.DescendingOrder
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    readonly property int totalCount: notifModel.count

    // 自带的 unreadNotificationsCount 在组件里一直是 0（它依赖“主通知组件”的语义），
    // 所以未读数自己算：上次打开面板之后新出现的通知条数。
    property var lastSeen: new Date()
    property int badgeCount: 0

    function recomputeBadge() {
        let n = 0
        for (let i = 0; i < notifModel.count; ++i) {
            const created = rowValue(i, NotificationManager.Notifications.CreatedRole, null)
            if (created && created > lastSeen)
                ++n
        }
        badgeCount = n
    }

    Connections {
        target: notifModel
        function onCountChanged() {
            root.recomputeBadge()
        }
    }

    function rowValue(row, role, fallback) {
        const idx = notifModel.index(row, 0)
        if (!idx)
            return fallback
        const v = notifModel.data(idx, role)
        return (v === undefined || v === null) ? fallback : v
    }

    function cleanText(s) {
        return String(s || "")
            .replace(/<[^>]*>/g, " ")
            .replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&nbsp;/g, " ")
            .replace(/\s+/g, " ").trim()
    }

    function timeText(when) {
        if (!when)
            return ""
        const now = new Date()
        const sameDay = when.getFullYear() === now.getFullYear()
                && when.getMonth() === now.getMonth()
                && when.getDate() === now.getDate()
        return sameDay ? Qt.formatTime(when, "HH:mm")
                       : Qt.formatDateTime(when, "d MMM HH:mm")
    }

    function appIconName(row) {
        return rowValue(row, NotificationManager.Notifications.ApplicationIconNameRole, "")
            || rowValue(row, NotificationManager.Notifications.IconNameRole, "")
            || "notifications"
    }

    function appLabel(row) {
        return cleanText(rowValue(row, NotificationManager.Notifications.ApplicationNameRole, "")
                         || rowValue(row, NotificationManager.Notifications.DesktopEntryRole, "Notification"))
    }

    function removeRow(row) {
        notifModel.close(notifModel.index(row, 0))
    }

    function openRow(row) {
        const idx = notifModel.index(row, 0)
        if (idx)
            notifModel.invokeDefaultAction(idx)
        root.expanded = false
    }

    // ==================== 命令执行 ====================
    property string updateState: "idle" // idle | checking | latest | update | error | missing
    property string updateDetail: "Click Check to look for updates"
    property var newsItems: []
    property string newsState: "idle" // idle | loading | ok | error

    P5Support.DataSource {
        id: exec
        engine: "executable"

        onNewData: function (command, data) {
            const out = String((data && data["stdout"]) || "") + String((data && data["stderr"]) || "")
            exec.disconnectSource(command)
            if (command.indexOf("azen-update-check") !== -1)
                root.handleUpdate(out)
            else if (command.indexOf("azen-kde-news") !== -1)
                root.handleNews(out)
        }
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    function pluginScript(name) {
        const url = Qt.resolvedUrl("../scripts/" + name).toString()
        return decodeURIComponent(url.replace("file://", ""))
    }

    function runUpdateCheck() {
        if (updateState === "checking")
            return
        updateState = "checking"
        updateDetail = "Checking…"
        exec.connectSource("sh " + shellQuote(pluginScript("azen-update-check")))
    }

    function openUpdater() {
        exec.connectSource("sh " + shellQuote(pluginScript("azen-open-updater")))
    }

    function fetchNews() {
        newsState = "loading"
        exec.connectSource("python3 " + shellQuote(pluginScript("azen-kde-news")))
    }

    function handleUpdate(text) {
        let status = ""
        let detail = ""
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i].trim()
            if (line.indexOf("STATUS=") === 0)
                status = line.substring(7)
            else if (line.indexOf("LOG:") === 0 && line.length > 4)
                detail = line.substring(4).trim()
        }
        detail = detail.replace(/^\[nvazen_update\]\s*/, "")
                       .replace(/（[^）]*）/g, "")
                       .replace(/\([^)]*\)/g, "")
                       .trim()
        updateState = status || "error"
        if (status === "latest") {
            updateDetail = "Up to date"
        } else if (status === "update") {
            // nvazen_update 的输出是中文，这里只取版本号，界面统一英文
            const version = detail.match(/v?\d+(?:\.\d+)+/)
            updateDetail = version ? ("Update available: " + version[0]) : "Update available"
        } else if (status === "missing") {
            updateDetail = "nvazen_update not found"
        } else {
            updateDetail = "Check failed, try again later"
        }
    }

    function handleNews(text) {
        const items = []
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i]
            if (line.indexOf("\t") < 0)
                continue
            const parts = line.split("\t")
            items.push({
                title: parts[0] || "",
                url: parts[1] || "",
                date: parts[2] || ""
            })
        }
        newsItems = items.slice(0, 4)
        newsState = newsItems.length > 0 ? "ok" : "error"
    }

    onExpandedChanged: function (isExpanded) {
        if (!isExpanded)
            return
        // 打开面板就算已读
        root.lastSeen = new Date()
        root.badgeCount = 0
        notifModel.lastRead = new Date()
        if (newsState === "idle")
            fetchNews()
    }

    // ==================== 面板上的铃铛 ====================
    compactRepresentation: MouseArea {
        id: bell
        hoverEnabled: true
        implicitWidth: Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.smallSpacing * 2
        implicitHeight: implicitWidth

        onClicked: root.expanded = !root.expanded

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.smallMedium
            height: width
            source: "notifications"
            isMask: false
        }

        // 未读角标
        Rectangle {
            visible: root.badgeCount > 0
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 1
            anchors.topMargin: 1
            width: Math.max(height, badgeText.implicitWidth + 5)
            height: 13
            radius: height / 2
            color: Kirigami.Theme.negativeTextColor
            border.width: 1
            border.color: Kirigami.Theme.backgroundColor

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: root.badgeCount > 99 ? "99+" : String(root.badgeCount)
                color: "white"
                font.pixelSize: 9
                font.bold: true
            }
        }
    }

    // ==================== 弹出面板 ====================
    fullRepresentation: PlasmaExtras.Representation {
        id: popup
        Layout.preferredWidth: Kirigami.Units.gridUnit * 25
        Layout.preferredHeight: Kirigami.Units.gridUnit * 36
        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            contentItem: RowLayout {
                spacing: Kirigami.Units.smallSpacing

                PC3.Label {
                    text: "Notifications"
                    font.weight: Font.DemiBold
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 2
                }

                PC3.Label {
                    text: root.totalCount > 0 ? ("· " + root.totalCount) : ""
                    opacity: 0.6
                }

                Item {
                    Layout.fillWidth: true
                }

                PC3.ToolButton {
                    icon.name: "edit-clear-all"
                    text: "Clear all"
                    display: PC3.AbstractButton.TextBesideIcon
                    enabled: root.totalCount > 0
                    onClicked: notifModel.clear()
                }
            }
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            // ---------- 通知历史 ----------
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                PC3.ScrollView {
                    anchors.fill: parent
                    visible: root.totalCount > 0

                    ListView {
                        id: notifList
                        clip: true
                        model: notifModel
                        spacing: Kirigami.Units.smallSpacing
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: NotificationItem {
                            width: ListView.view.width
                            appName: root.appLabel(index)
                            summary: root.cleanText(root.rowValue(index, NotificationManager.Notifications.SummaryRole, "Notification"))
                            body: root.cleanText(root.rowValue(index, NotificationManager.Notifications.BodyRole, ""))
                            iconName: root.appIconName(index)
                            timeText: root.timeText(root.rowValue(index, NotificationManager.Notifications.CreatedRole, null))
                            expired: root.rowValue(index, NotificationManager.Notifications.ExpiredRole, false)
                            onActivated: root.openRow(index)
                            onDismissed: root.removeRow(index)
                        }
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    visible: root.totalCount === 0
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        source: "notifications"
                        implicitWidth: Kirigami.Units.iconSizes.huge
                        implicitHeight: implicitWidth
                        opacity: 0.35
                    }

                    PC3.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No notifications"
                        opacity: 0.6
                    }
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            // ---------- 卡片 1：NVazen 更新 ----------
            Rectangle {
                id: updateCard
                Layout.fillWidth: true
                implicitHeight: updateRow.implicitHeight + Kirigami.Units.largeSpacing * 1.6
                radius: 8
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                               Kirigami.Theme.textColor.b, 0.06)
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                                      Kirigami.Theme.textColor.b, 0.12)

                RowLayout {
                    id: updateRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Kirigami.Units.largeSpacing
                    anchors.rightMargin: Kirigami.Units.smallSpacing
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "system-software-update"
                        implicitWidth: Kirigami.Units.iconSizes.smallMedium
                        implicitHeight: implicitWidth
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        PC3.Label {
                            text: "NVazen Update"
                            font.weight: Font.DemiBold
                        }

                        PC3.Label {
                            Layout.fillWidth: true
                            text: root.updateDetail
                            opacity: 0.65
                            elide: Text.ElideRight
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            color: root.updateState === "update"
                                   ? Kirigami.Theme.positiveTextColor
                                   : Kirigami.Theme.textColor
                        }
                    }

                    PC3.Button {
                        text: root.updateState === "checking" ? "Checking…" : "Check"
                        icon.name: "view-refresh"
                        enabled: root.updateState !== "checking"
                        onClicked: root.runUpdateCheck()
                    }

                    PC3.ToolButton {
                        icon.name: "arrow-right"
                        text: "Open updater"
                        display: PC3.AbstractButton.IconOnly
                        onClicked: root.openUpdater()

                        PC3.ToolTip.visible: hovered
                        PC3.ToolTip.text: "Open the NVazen updater"
                    }
                }
            }

            // ---------- 卡片 2：KDE 动态 ----------
            Rectangle {
                id: newsCard
                Layout.fillWidth: true
                implicitHeight: newsColumn.implicitHeight + Kirigami.Units.largeSpacing * 1.6
                radius: 8
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                               Kirigami.Theme.textColor.b, 0.06)
                border.width: 1
                border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                                      Kirigami.Theme.textColor.b, 0.12)

                ColumnLayout {
                    id: newsColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Kirigami.Units.largeSpacing
                    anchors.rightMargin: Kirigami.Units.smallSpacing
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        Kirigami.Icon {
                            source: "applications-internet"
                            implicitWidth: Kirigami.Units.iconSizes.smallMedium
                            implicitHeight: implicitWidth
                        }

                        PC3.Label {
                            Layout.fillWidth: true
                            text: "KDE News"
                            font.weight: Font.DemiBold
                        }

                        PC3.ToolButton {
                            icon.name: "view-refresh"
                            text: "Refresh"
                            display: PC3.AbstractButton.IconOnly
                            enabled: root.newsState !== "loading"
                            onClicked: root.fetchNews()

                            PC3.ToolTip.visible: hovered
                            PC3.ToolTip.text: "Refresh KDE news"
                        }
                    }

                    PC3.Label {
                        Layout.fillWidth: true
                        visible: root.newsState === "loading"
                        text: "Loading…"
                        opacity: 0.6
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }

                    PC3.Label {
                        Layout.fillWidth: true
                        visible: root.newsState === "error"
                        text: "Could not load KDE news. Try again later."
                        opacity: 0.6
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }

                    Repeater {
                        model: root.newsItems

                        delegate: Item {
                            Layout.fillWidth: true
                            implicitHeight: newsLine.implicitHeight

                            PC3.Label {
                                id: newsLine
                                width: parent.width
                                text: (modelData.date ? modelData.date + "  " : "") + modelData.title
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                opacity: 0.85
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.url)
                                        Qt.openUrlExternally(modelData.url)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
