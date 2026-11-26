/*
    SPDX-FileCopyrightText: 2026 BigLinux

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "file:///usr/lib/qt6/qml/org/kde/breeze/components" as Breeze

// A compact toolbar button: outline icon beside its label, which stays
// shown because an icon alone does not say which button suspends and which
// shuts down.
Breeze.ActionButton {
    id: root

    icon.width: Kirigami.Units.iconSizes.smallMedium
    icon.height: Kirigami.Units.iconSizes.smallMedium
    font.pointSize: Kirigami.Theme.defaultFont.pointSize
    // The focus border marks focus here.
    font.underline: false
    leftInset: 0
    rightInset: 0
    horizontalPadding: Kirigami.Units.largeSpacing
    // Both set: Breeze's button has no bottom padding, which leaves the
    // label above the middle of the hover background.
    topPadding: Kirigami.Units.smallSpacing * 1.5
    bottomPadding: Kirigami.Units.smallSpacing * 1.5
    spacing: Kirigami.Units.smallSpacing * 2

    // An asset named like a theme icon (keyboard.svg) loads the theme's icon
    // instead, so the names stay unique.
    readonly property var biglinuxIcons: ({
        "system-suspend": "assets/suspend.svg",
        "system-reboot": "assets/restart.svg",
        "system-shutdown": "assets/shutdown.svg",
        "system-user-prompt": "assets/change_user.svg",
        "system-user-list": "assets/list-user.svg",
        "biglinux-repair": "assets/repair.svg",
        "biglinux-keyboard": "assets/osk.svg",
    })

    background: Rectangle {
        radius: Kirigami.Units.cornerRadius * 2
        color: Qt.rgba(1, 1, 1, root.down ? 0.16 : (root.hovered ? 0.1 : 0))
        border.width: root.visualFocus ? 2 : 0
        border.color: Kirigami.Theme.highlightColor
    }

    contentItem: Row {
        spacing: root.spacing
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            source: root.biglinuxIcons[root.icon.name] ? Qt.resolvedUrl(root.biglinuxIcons[root.icon.name]) : root.icon.name
            implicitWidth: root.icon.width
            implicitHeight: root.icon.height
            active: root.hovered || root.activeFocus
        }
        PlasmaComponents3.Label {
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: Text.NoWrap
            text: root.Kirigami.MnemonicData.richTextLabel
            textFormat: Text.StyledText
            font: root.font
        }
    }
}
