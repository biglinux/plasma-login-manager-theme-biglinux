/*
    SPDX-FileCopyrightText: 2026 BigLinux

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.login as PlasmaLogin
import org.kde.plasma.workspace.keyboardlayout as Keyboards
import "file:///usr/lib/qt6/qml/org/kde/breeze/components" as Breeze

// The BigLinux look over Plasma's own login form: a translucent card with the
// clock and the action buttons, and fields in the BigLinux Plasma style.
// Everything the login screen sets on this type still reaches the original.
Breeze.SessionManagementScreen {
    id: screen

    // Not children: the original puts children into the prompt column.
    readonly property Item decoration: Item {
        parent: screen
        anchors.fill: parent
        z: -1

        PlasmaClock.Clock {
            id: clockSource
        }

        // The control backgrounds follow the BigLinux Plasma style: rounded
        // rectangles with a thin outline that takes the accent color on focus.
        // Each is created as the control's background, so parent is the control.
        Component {
            id: fieldBackground
            Rectangle {
                readonly property Item control: parent
                radius: Kirigami.Units.cornerRadius * 3
                color: Qt.rgba(1, 1, 1, control?.hovered ? 0.14 : 0.1)
                // Typing anywhere reaches the password field, so focus needs no
                // accent; the outline only brightens, which still tells the
                // user name field from the password one on Other….
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, control?.activeFocus ? 0.8 : 0.4)
            }
        }

        // The login button is a keyboard's ISO Enter key, the shape of the
        // Enter icon: a grey L keycap whose top face sits on visible walls,
        // deeper at the front as seen from above. Pressed, the whole key sinks
        // and its shadow tightens.
        Component {
            id: loginButtonBackground
            Item {
                id: key
                readonly property Item control: parent
                readonly property bool pressed: control?.down ?? false
                readonly property real travel: Math.max(2, Math.round(Kirigami.Units.gridUnit / 7))
                readonly property real side: Math.max(2, Math.round(Kirigami.Units.gridUnit / 8))
                readonly property real front: side * 2.5
                readonly property real radius: Kirigami.Units.cornerRadius
                readonly property color legendColor: "#2e3238"
                // The stack is disabled from the login request to its answer.
                readonly property bool checking: !(screen.QQC2.StackView.view?.enabled ?? true)

                // An SVG path of the L inside the given edges, every corner
                // rounded, the inner one included.
                function lShape(left, topEdge, right, bottom, notchRight, notchBottom) {
                    const points = [[notchRight, topEdge], [right, topEdge], [right, bottom], [left, bottom], [left, notchBottom], [notchRight, notchBottom]];
                    const toward = (from, to) => {
                        const length = Math.hypot(to[0] - from[0], to[1] - from[1]);
                        const step = Math.min(radius, length / 2) / length;
                        return [from[0] + (to[0] - from[0]) * step, from[1] + (to[1] - from[1]) * step];
                    };
                    let path = "";
                    for (let i = 0; i < points.length; i++) {
                        const corner = points[i];
                        const before = toward(corner, points[(i + points.length - 1) % points.length]);
                        const after = toward(corner, points[(i + 1) % points.length]);
                        path += (i === 0 ? "M " : " L ") + before[0] + " " + before[1];
                        path += " Q " + corner[0] + " " + corner[1] + " " + after[0] + " " + after[1];
                    }
                    return path + " Z";
                }

                Item {
                    id: cap
                    // Smaller than the button, which the layout sizes to the
                    // field's height; the whole button still takes the click.
                    readonly property real size: Math.round(Math.min(key.width, key.height) * 0.82)
                    width: size
                    height: size - key.travel
                    x: (key.width - width) / 2
                    y: (key.height - size) / 2 + (key.pressed ? key.travel : 0)
                    // The notch the L leaves at the top left, as in the icon.
                    readonly property real notchX: Math.round(width * 0.36)
                    readonly property real notchY: Math.round(height * 0.36)

                    // Qt Quick's software renderer draws no effects: there the key
                    // goes without its shadow rather than not at all.
                    layer.enabled: !screen.softwareRendering
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: "black"
                        shadowOpacity: key.pressed ? 0.2 : 0.3
                        shadowBlur: key.pressed ? 0.1 : 0.25
                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: key.pressed ? 0.5 : key.travel
                    }

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        // The walls.
                        ShapePath {
                            strokeColor: "#4b4f56"
                            strokeWidth: 1
                            fillGradient: LinearGradient {
                                y1: 0
                                y2: cap.height
                                GradientStop { position: 0; color: "#a9adb4" }
                                GradientStop { position: 1; color: "#6c7078" }
                            }
                            PathSvg {
                                path: key.lShape(0.5, 0.5, cap.width - 0.5, cap.height - 0.5, cap.notchX, cap.notchY)
                            }
                        }
                        // The top face, lighter where the light hits.
                        ShapePath {
                            strokeColor: key.control?.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(1, 1, 1, 0.7)
                            strokeWidth: key.control?.visualFocus ? 2 : 1
                            fillGradient: LinearGradient {
                                y1: key.side * 0.5
                                y2: cap.height - key.front
                                GradientStop { position: 0; color: key.control?.hovered ? "#fbfbfc" : "#f1f2f4" }
                                GradientStop { position: 1; color: key.control?.hovered ? "#e2e4e8" : "#d4d7dc" }
                            }
                            PathSvg {
                                path: key.lShape(key.side, key.side * 0.5, cap.width - key.side, cap.height - key.front, cap.notchX + key.side, cap.notchY + key.side * 0.5)
                            }
                        }
                    }

                    // The legend: the icon's return arrow, down the tall part
                    // and back along the wide one, at the icon's proportions.
                    Shape {
                        anchors.fill: parent
                        visible: !key.checking
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            id: arrow
                            readonly property real bend: cap.height * 0.62
                            readonly property real head: cap.width * 0.1
                            strokeColor: key.legendColor
                            strokeWidth: Math.max(1.5, Kirigami.Units.gridUnit / 10)
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            startX: cap.width * 0.7
                            startY: cap.height * 0.28
                            PathLine { x: cap.width * 0.7; y: arrow.bend }
                            PathLine { x: cap.width * 0.32; y: arrow.bend }
                            PathMove { x: cap.width * 0.32 + arrow.head; y: arrow.bend - arrow.head }
                            PathLine { x: cap.width * 0.32; y: arrow.bend }
                            PathLine { x: cap.width * 0.32 + arrow.head; y: arrow.bend + arrow.head }
                        }
                    }

                    // A spinner in the legend's color while the password is
                    // checked; it turns only then.
                    Shape {
                        id: spinner
                        x: (cap.width - width) / 2
                        y: cap.notchY + (cap.height - key.front - cap.notchY - height) / 2
                        width: Kirigami.Units.iconSizes.small
                        height: width
                        visible: key.checking
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: key.legendColor
                            strokeWidth: Math.max(1.5, Kirigami.Units.gridUnit / 10)
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: spinner.width / 2
                                centerY: spinner.height / 2
                                radiusX: spinner.width / 2 - 1
                                radiusY: spinner.height / 2 - 1
                                startAngle: 0
                                sweepAngle: 270
                            }
                        }
                        RotationAnimator on rotation {
                            from: 0
                            to: 360
                            duration: 900
                            loops: Animation.Infinite
                            running: spinner.visible
                        }
                    }
                }
            }
        }

        // Plasma's notice above the field (failed login, Caps Lock, PAM
        // messages) as a tinted pill with an icon that names its kind.
        Component {
            id: noticeDecoration
            Item {
                id: notice
                readonly property Item label: parent
                readonly property bool failed: label.text.includes(i18nd("plasma_login", "Login Failed"))
                readonly property bool capsLock: label.text.includes(i18nd("plasma_login", "Caps Lock is on"))
                // Solid pills in the theme's hues at lightnesses that keep the
                // text above 4.5:1: white on a deep red, near-black on amber and
                // on white. The theme's own text tones are too light for that.
                readonly property color fill: failed ? Qt.hsla(Kirigami.Theme.negativeTextColor.hslHue, 0.65, 0.4, 1)
                                            : capsLock ? Qt.hsla(Kirigami.Theme.neutralTextColor.hslHue, 0.95, 0.55, 1)
                                                       : Qt.rgba(1, 1, 1, 0.92)
                readonly property color ink: failed ? "white" : "#1b1e20"
                // The label spans the form; its text is centered in it.
                readonly property real labelWidth: label.width - label.leftPadding - label.rightPadding
                readonly property real textWidth: Math.min(noticeMetrics.advanceWidth, labelWidth)
                readonly property real textX: label.leftPadding + (labelWidth - textWidth) / 2
                anchors.fill: parent
                // Under the label's own text.
                z: -1
                visible: label.text.length > 0
                TextMetrics {
                    id: noticeMetrics
                    font: notice.label.font
                    text: notice.label.text
                }
                Component.onCompleted: label.color = Qt.binding(() => notice.ink)
                Rectangle {
                    x: icon.x - Kirigami.Units.largeSpacing
                    width: notice.textX + notice.textWidth + Kirigami.Units.largeSpacing - x
                    height: parent.height
                    radius: Math.min(height / 2, Kirigami.Units.cornerRadius * 3)
                    color: notice.fill
                }
                Kirigami.Icon {
                    id: icon
                    x: notice.textX - width - Kirigami.Units.smallSpacing * 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: Kirigami.Units.iconSizes.small
                    height: width
                    source: notice.failed ? "dialog-error-symbolic"
                                          : notice.capsLock ? "input-caps-on" : "dialog-information-symbolic"
                    isMask: true
                    color: notice.ink
                }
            }
        }

        Component {
            id: selectorBackground
            Rectangle {
                readonly property Item control: parent
                radius: Kirigami.Units.cornerRadius * 2
                // A set-once choice: quieter than the password field.
                color: Qt.rgba(1, 1, 1, control?.hovered || control?.popup?.visible ? 0.1 : 0)
                border.width: control?.visualFocus ? 2 : 0
                border.color: Kirigami.Theme.highlightColor
            }
        }

        Component {
            id: sessionSelector
            PlasmaComponents3.ComboBox {
                id: selector
                // As wide as the chosen desktop's name, centered under the
                // password field rather than the field and its key. Plasma's own
                // measure of the entries loops through the custom background.
                property real fieldCenter: -1
                Layout.alignment: Qt.AlignHCenter
                Layout.rightMargin: fieldCenter < 0 ? 0 : Math.max(0, parent.width - 2 * fieldCenter)
                implicitWidth: leftPadding + nameMetrics.advanceWidth + rightPadding
                implicitHeight: Kirigami.Units.gridUnit * 2
                visible: screen.desktopSessions.length > 1 && !screen.repairMode
                model: screen.desktopSessions.map(session => session.name)
                currentIndex: screen.desktopSessions.findIndex(session => session.index === PlasmaLogin.GreeterState.sessionIndex)
                TextMetrics {
                    id: nameMetrics
                    font: selector.contentItem.font
                    text: selector.displayText
                }
                contentItem: PlasmaComponents3.Label {
                    text: selector.displayText
                    color: screen.Kirigami.Theme.textColor
                    // The same quiet tone as the Repair button beside it.
                    opacity: 0.85
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                indicator: Shape {
                    x: selector.width - width - Kirigami.Units.largeSpacing
                    y: (selector.height - height) / 2
                    width: Kirigami.Units.gridUnit * 0.6
                    height: width / 2
                    opacity: 0.85
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: screen.Kirigami.Theme.textColor
                        strokeWidth: 1.5
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        startX: 0
                        startY: 0
                        PathLine { x: selector.indicator.width / 2; y: selector.indicator.height }
                        PathLine { x: selector.indicator.width; y: 0 }
                    }
                }
                Accessible.name: i18nd("plasma-login-manager-theme-biglinux", "Desktop: %1", currentText)
                // Before the ComboBox's own search by letter, which would keep
                // typed characters from the password field; Space still opens it.
                Keys.onPressed: event => screen.typeIntoPassword(event, false)
                onActivated: index => PlasmaLogin.GreeterState.sessionIndex = screen.desktopSessions[index].index
                Binding {
                    target: PlasmaLogin.GreeterState
                    property: "greeterHasSessionButtonPopup"
                    value: true
                    when: selector.popup.visible
                }
            }
        }

        Component {
            id: repairBanner
            RowLayout {
                Layout.fillWidth: true
                visible: screen.repairMode
                spacing: Kirigami.Units.smallSpacing
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    text: i18nd("plasma-login-manager-theme-biglinux", "Repair mode: type your password to open System Recovery.")
                    wrapMode: Text.WordWrap
                    Accessible.role: Accessible.StaticText
                }
                PlasmaComponents3.Button {
                    text: i18nd("plasma-login-manager-theme-biglinux", "Cancel")
                    onClicked: screen.leaveRepairMode()
                }
            }
        }

        Component {
            id: userRing
            // Created inside a user delegate, so parent is the delegate.
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -Kirigami.Units.smallSpacing
                width: parent.faceSize + Kirigami.Units.smallSpacing * 2
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: Kirigami.Theme.highlightColor
                visible: parent.isCurrent
            }
        }

        Component {
            id: fieldIcon
            Kirigami.Icon {
                anchors.left: parent.left
                anchors.leftMargin: Kirigami.Units.largeSpacing
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: Kirigami.Units.iconSizes.small
                implicitHeight: Kirigami.Units.iconSizes.small
                // The card's text color: inside a field Kirigami would give the
                // field's own, dark one.
                isMask: true
                color: screen.Kirigami.Theme.textColor
                opacity: 0.7
            }
        }

        // The same image the wallpaper process shows, cropped the same way, so
        // the card can blur just the part behind it.
        Image {
            id: wallpaperCopy
            // Back where the wallpaper is, against the screen's shift.
            y: -screen.centerOffset
            width: screen.width
            height: screen.windowHeight
            source: screen.cardBlur ? "file:///var/lib/plasmalogin/biglinux-wallpaper" : ""
            // Half the screen's resolution: the blur leaves no detail a full
            // one would keep, at a quarter of the memory.
            sourceSize: Qt.size(width * Screen.devicePixelRatio / 2, height * Screen.devicePixelRatio / 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
            onStatusChanged: blurSource.scheduleUpdate()
        }

        Item {
            id: card
            readonly property real padding: screen.gap * 1.5
            // 62% of the screen, kept between 54 and 64 grid units, and never
            // closer than 2 grid units to the screen's edges.
            readonly property real preferredWidth: Math.max(Kirigami.Units.gridUnit * 54, Math.min(screen.width * 0.62, Kirigami.Units.gridUnit * 64))
            width: Math.min(screen.width - Kirigami.Units.gridUnit * 4, preferredWidth)
            x: (screen.width - width) / 2
            y: clockColumn.visible ? clockColumn.y + clockColumn.glyphTop - screen.clockSpace : (screen.userList.visible ? screen.userList.y : screen.formTop) - padding
            height: actionColumn.y + actionColumn.height + screen.gap * 0.75 - y

            ShaderEffectSource {
                id: blurSource
                anchors.fill: parent
                sourceItem: wallpaperCopy
                sourceRect: Qt.rect(card.x, card.y - wallpaperCopy.y, card.width, card.height)
                textureSize: Qt.size(card.width / 2, card.height / 2)
                visible: false
                // The wallpaper does not change under the card: captured again
                // only when the card moves or the image loads.
                live: false
                onSourceRectChanged: scheduleUpdate()
            }

            MultiEffect {
                anchors.fill: parent
                source: blurSource
                visible: screen.cardBlur && wallpaperCopy.status === Image.Ready
                blurEnabled: true
                blurMax: 64
                blur: 1.0
                blurMultiplier: 1.0
                maskEnabled: true
                maskSource: cardMask
            }

            Rectangle {
                id: cardMask
                anchors.fill: parent
                radius: Kirigami.Units.cornerRadius * 3
                visible: false
                layer.enabled: screen.cardBlur
                layer.textureSize: Qt.size(width / 2, height / 2)
            }

            Rectangle {
                anchors.fill: parent
                radius: cardMask.radius
                color: Qt.rgba(0.118, 0.118, 0.118, 0.6)
                // Keeps the edge visible on dark wallpapers.
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.12)
            }

            // Sets the actions apart as the card's footer.
            Rectangle {
                x: card.padding
                width: card.width - card.padding * 2
                y: actionColumn.y - card.y - screen.gap * 0.75
                height: 1
                color: Qt.rgba(1, 1, 1, 0.1)
            }
        }

        Column {
            id: clockColumn
            anchors.horizontalCenter: parent.horizontalCenter
            // Centered between the card's top edge and the users.
            y: screen.avatarTop - height - screen.clockSpace
            visible: PlasmaLogin.Settings.showClock
            // The time's line box starts above its digits; spacing is measured
            // from the digits.
            readonly property real glyphTop: timeMetrics.ascent + timeMetrics.tightBoundingRect(timeLabel.text).y

            FontMetrics {
                id: timeMetrics
                font: timeLabel.font
            }

            PlasmaComponents3.Label {
                id: timeLabel
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clockSource.dateTime, Qt.locale(), Locale.ShortFormat)
                font.pointSize: 32
                font.weight: Font.Light
            }
            PlasmaComponents3.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clockSource.dateTime, Qt.locale(), Locale.LongFormat)
                font.pointSize: 13
                opacity: 0.75
            }
        }

        // Shown when the users do not all fit in the card; each step selects the
        // next user, which scrolls the list.
        Repeater {
            model: [-1, 1]
            delegate: QQC2.AbstractButton {
                id: arrow
                required property int modelData
                readonly property bool overflow: screen.userList.visible && screen.userList.count * screen.userList.userItemWidth > screen.userList.width
                // Shown only toward a side that still has users.
                visible: overflow && (modelData < 0 ? screen.userList.currentIndex > 0 : screen.userList.currentIndex < screen.userList.count - 1)
                // Beside the users they scroll.
                x: modelData < 0 ? (screen.width - screen.userListWidth) / 2 - width - Kirigami.Units.largeSpacing
                                 : (screen.width + screen.userListWidth) / 2 + Kirigami.Units.largeSpacing
                y: screen.userList.y + screen.userList.topMargin + Kirigami.Units.gridUnit * 3.5 - height / 2
                implicitWidth: Kirigami.Units.gridUnit * 2.5
                implicitHeight: implicitWidth
                focusPolicy: Qt.TabFocus
                text: modelData < 0 ? i18nd("plasma-login-manager-theme-biglinux", "Previous user") : i18nd("plasma-login-manager-theme-biglinux", "Next user")
                Accessible.name: text
                PlasmaComponents3.ToolTip.text: text
                PlasmaComponents3.ToolTip.visible: hovered

                background: Rectangle {
                    radius: width / 2
                    color: Qt.rgba(1, 1, 1, arrow.down ? 0.24 : (arrow.hovered ? 0.16 : 0.08))
                    border.width: arrow.visualFocus ? 2 : 1
                    border.color: arrow.visualFocus ? screen.Kirigami.Theme.highlightColor : Qt.rgba(1, 1, 1, 0.14)
                    Behavior on color {
                        ColorAnimation {
                            duration: Kirigami.Units.shortDuration
                        }
                    }
                }

                // A thin rounded chevron, drawn so it keeps its stroke at any scale.
                contentItem: Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        id: chevron
                        readonly property real half: arrow.width * 0.1
                        readonly property real centerX: arrow.width / 2 + (arrow.modelData < 0 ? -half / 2 : half / 2)
                        strokeColor: screen.Kirigami.Theme.textColor
                        strokeWidth: Math.max(2, Kirigami.Units.gridUnit / 8)
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        startX: centerX - arrow.modelData * half
                        startY: arrow.height / 2 - half * 2
                        PathLine {
                            x: chevron.centerX + arrow.modelData * chevron.half
                            y: arrow.height / 2
                        }
                        PathLine {
                            x: chevron.centerX - arrow.modelData * chevron.half
                            y: arrow.height / 2 + chevron.half * 2
                        }
                    }
                }
                onClicked: {
                    if (modelData < 0) {
                        screen.userList.decrementCurrentIndex();
                    } else {
                        screen.userList.incrementCurrentIndex();
                    }
                }
            }
        }

        // The card's footer: logging in differently on the left, the
        // machine's power on the right.
        Item {
            id: actionColumn
            x: card.x + card.padding
            width: card.width - card.padding * 2
            // Along the card's bottom edge, below the form. Its divider sits
            // as far below the password field as the field sits below the
            // selected user's name, so the field stays centered between them
            // with or without the desktop choice under it.
            y: Math.max(screen.formBottom + screen.gap * 0.75, screen.fieldBottom + screen.spaceAboveField) + screen.gap * 0.75
            height: Math.max(loginActions.height, actionRow.height)

            // Logging in differently; Plasma's Other… joins at the end.
            Row {
                id: loginActions
                spacing: Kirigami.Units.smallSpacing

                // Plasma's on-screen keyboard button, moved from the screen's
                // corner into the card.
                ActionButton {
                    icon.name: "biglinux-keyboard"
                    text: i18nd("plasma-login-manager-theme-biglinux", "Keyboard")
                    readonly property string description: Keyboards.KWinVirtualKeyboard.visible
                        ? i18nd("plasma-login-manager-theme-biglinux", "Hide the on-screen keyboard")
                        : i18nd("plasma-login-manager-theme-biglinux", "Show the on-screen keyboard")
                    Accessible.description: description
                    PlasmaComponents3.ToolTip.text: description
                    PlasmaComponents3.ToolTip.visible: hovered
                    onClicked: {
                        if (Keyboards.KWinVirtualKeyboard.visible) {
                            Keyboards.KWinVirtualKeyboard.active = false;
                        } else {
                            screen.footer?.oskActivated();
                            Keyboards.KWinVirtualKeyboard.forceActivate();
                        }
                    }
                }

                // The way in when the desktop no longer starts.
                ActionButton {
                    visible: screen.repairSessionIndex >= 0 && !screen.repairMode
                    icon.name: "biglinux-repair"
                    text: i18nd("plasma-login-manager-theme-biglinux", "Repair")
                    Accessible.description: screen.repairDescription
                    PlasmaComponents3.ToolTip.text: screen.repairDescription
                    PlasmaComponents3.ToolTip.visible: hovered
                    onClicked: screen.enterRepairMode()
                }
            }

            // The login screen's power buttons move here.
            Row {
                id: actionRow
                anchors.right: parent.right
                spacing: Kirigami.Units.smallSpacing
            }
        }
    }

    // The card rises into place as the form fades in on waking, and fades out
    // slowly when the screen idles, as Plasma's idle clock fades in; nothing
    // moves in between. The fade replaces the stack's own, which is quick.
    readonly property bool uiVisible: PlasmaLogin.GreeterState.activeWindow === Window.window
    opacity: uiVisible ? 1 : 0
    Behavior on opacity {
        id: fade
        NumberAnimation {
            // From the value being faded to: uiVisible's own bindings update
            // after the animation has started.
            duration: fade.targetValue > 0 ? Kirigami.Units.longDuration : Kirigami.Units.veryLongDuration * 2
            easing.type: Easing.InOutQuad
        }
    }
    onUiVisibleChanged: {
        if (uiVisible) {
            entrance.restart();
        }
    }
    // Plasma places the users at the middle of the screen and the form under
    // them; the whole screen shifts so the card is what sits in the middle.
    readonly property real centerOffset: Math.round((windowHeight - card.height) / 2 - card.y)
    transform: [
        Translate {
            y: screen.centerOffset
        },
        Translate {
            id: rise
        }
    ]
    readonly property NumberAnimation entrance: NumberAnimation {
        target: rise
        property: "y"
        from: Kirigami.Units.gridUnit * 0.75
        to: 0
        duration: Kirigami.Units.veryLongDuration
        easing.type: Easing.OutCubic
    }

    // Layout: the card wraps the clock, the users, the form and the buttons.
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    readonly property real windowHeight: Window.height > 0 ? Window.height : height
    // The space between the card's parts follows the screen height.
    readonly property real gap: Math.max(Kirigami.Units.gridUnit * 2, windowHeight * 0.045)
    // Whole users only, an odd number so the selected one stays centered,
    // leaving room for the arrows.
    readonly property real userListWidth: {
        const room = card.width - card.padding * 2 - (Kirigami.Units.gridUnit * 2.5 + Kirigami.Units.largeSpacing) * 2;
        let shown = Math.max(1, Math.floor(room / userList.userItemWidth));
        if (shown % 2 === 0) {
            shown -= 1;
        }
        return shown * userList.userItemWidth;
    }
    property Item formColumn: null
    property real formTop: height / 2
    property real formBottom: height / 2
    property Item passwordField: null

    // Typing a character or Backspace with any other control focused goes to
    // the password field. Keys a control uses (Space and Enter on a button,
    // arrows in the user list, Tab) and shortcuts with Ctrl, Alt or Meta stay
    // where they are; the user name field on Other… keeps what it accepts.
    Keys.onPressed: event => typeIntoPassword(event, true)
    function typeIntoPassword(event, withSpace) {
        const field = passwordField;
        if (!field?.visible || !field.enabled || field.activeFocus
            || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            return;
        }
        if (event.key === Qt.Key_Backspace) {
            field.forceActiveFocus();
            if (field.cursorPosition > 0) {
                field.remove(field.cursorPosition - 1, field.cursorPosition);
            }
            event.accepted = true;
        } else if (event.text.length > 0 && event.text.codePointAt(0) >= 0x20 && event.text !== "\u007f"
                   && (withSpace || event.text !== " ")) {
            field.forceActiveFocus();
            field.insert(field.cursorPosition, event.text);
            event.accepted = true;
        }
    }
    property real fieldBottom: formBottom
    // From the selected user's name to the password field; 0 without a list.
    property real spaceAboveField: 0
    // The selected user's ring, or the form when the list is hidden.
    readonly property real avatarTop: userList.visible ? userList.y + userList.topMargin : formTop
    readonly property real clockSpace: gap * 1.2

    function measureForm() {
        if (formColumn) {
            formTop = formColumn.mapToItem(screen, 0, 0).y;
            formBottom = formColumn.mapToItem(screen, 0, formColumn.height).y;
        }
        if (passwordField) {
            const fieldTop = passwordField.mapToItem(screen, 0, 0).y;
            fieldBottom = fieldTop + passwordField.height;
            const name = userList.visible ? userList.currentItem?.children.find(child => child instanceof T.Label) : null;
            spaceAboveField = name ? Math.max(0, fieldTop - name.mapToItem(screen, 0, name.height).y) : 0;
        }
    }
    readonly property Connections userListGeometryWatch: Connections {
        target: screen.userList
        function onYChanged() { Qt.callLater(screen.measureForm); }
        function onCurrentItemChanged() { Qt.callLater(screen.measureForm); }
    }

    readonly property Connections formWatch: Connections {
        target: screen.formColumn
        function onHeightChanged() { Qt.callLater(screen.measureForm); }
        function onYChanged() { Qt.callLater(screen.measureForm); }
    }
    onHeightChanged: Qt.callLater(measureForm)

    // Only the card blurs the wallpaper: Plasma Login would blur all of it
    // while the form shows. This needs the wallpaper to be the image this
    // package configures, and a GPU: without one Qt Quick draws in software,
    // where no blur runs, and Plasma Login's own blur stays.
    readonly property bool cardBlur: PlasmaLogin.Settings.wallpaperPluginId === "org.kde.image" && !softwareRendering
    readonly property Connections blurWatch: Connections {
        target: PlasmaLogin.BlurScreenBridge
        enabled: screen.cardBlur
        function onActiveWindowChanged() {
            if (PlasmaLogin.BlurScreenBridge.activeWindow !== null) {
                PlasmaLogin.BlurScreenBridge.activeWindow = null;
            }
        }
    }

    // System Recovery's session (big-recovery): reached through Repair only,
    // and never kept as the session of the next login.
    readonly property string repairSessionFile: "big-recovery.desktop"
    readonly property string repairDescription: i18nd("plasma-login-manager-theme-biglinux", "Opens System Recovery, to fix the system when the desktop does not start.")
    property int repairSessionIndex: -1
    property var desktopSessions: []
    readonly property bool repairMode: RepairState.active

    function readSessions() {
        const model = PlasmaLogin.SessionModel;
        repairSessionIndex = model.indexOfData(repairSessionFile, model.FileNameRole);
        const sessions = [];
        for (let row = 0; row < model.rowCount(); row++) {
            if (row !== repairSessionIndex) {
                sessions.push({ index: row, name: model.data(model.index(row, 0), Qt.DisplayRole) });
            }
        }
        // "Plasma (Wayland)" tells apart Plasma's X11 and Wayland sessions; the
        // display server is dropped from a name no other session shares.
        const displayServer = /\s*\((Wayland|X11)\)$/i;
        for (const session of sessions) {
            const base = session.name.replace(displayServer, "");
            if (sessions.filter(other => other.name.replace(displayServer, "") === base).length === 1) {
                session.name = base;
            }
        }
        desktopSessions = sessions;
        applyRepairSession();
    }

    // System Recovery is reached through Repair only. In repair mode, a
    // session chosen meanwhile (another user's last one) becomes the session
    // to return to; otherwise a user whose last login went to System Recovery
    // gets the desktop back.
    function applyRepairSession() {
        if (repairSessionIndex < 0) {
            return;
        }
        const current = PlasmaLogin.GreeterState.sessionIndex;
        if (RepairState.active) {
            if (current >= 0 && current !== repairSessionIndex) {
                RepairState.sessionBefore = current;
                PlasmaLogin.GreeterState.sessionIndex = repairSessionIndex;
            }
        } else if (current === repairSessionIndex && desktopSessions.length > 0) {
            PlasmaLogin.GreeterState.sessionIndex = desktopSessions[0].index;
        }
    }

    function enterRepairMode() {
        RepairState.sessionBefore = PlasmaLogin.GreeterState.sessionIndex;
        RepairState.active = true;
        PlasmaLogin.GreeterState.sessionIndex = repairSessionIndex;
        screen.mainPasswordBox?.forceActiveFocus();
    }

    function leaveRepairMode() {
        RepairState.active = false;
        PlasmaLogin.GreeterState.sessionIndex = RepairState.sessionBefore;
        screen.mainPasswordBox?.forceActiveFocus();
    }

    // Not children either, for the same reason as the decoration.
    readonly property Connections sessionModelWatch: Connections {
        target: PlasmaLogin.SessionModel
        function onModelReset() {
            screen.readSessions();
        }
    }

    readonly property Connections greeterStateWatch: Connections {
        target: PlasmaLogin.GreeterState
        function onSessionIndexChanged() {
            screen.applyRepairSession();
        }
        // The login starts System Recovery, but the desktop is what gets
        // remembered for the next one.
        function onLastLoggedInSessionChanged() {
            if (RepairState.active && PlasmaLogin.GreeterState.lastLoggedInSession === screen.repairSessionFile) {
                const model = PlasmaLogin.SessionModel;
                PlasmaLogin.GreeterState.lastLoggedInSession = model.data(model.index(RepairState.sessionBefore, 0), model.FileNameRole);
            }
        }
    }

    actionItemsVisible: false
    // The original sizes its button grid from its first child, so one empty
    // item stays behind when the buttons move.
    readonly property Item actionPlaceholder: Item {}
    onActionItemsChanged: {
        const items = [];
        for (let i = 0; i < screen.actionItems.length; i++) {
            // Hibernate has no icon in this set, and the SDDM theme never offered it.
            if (screen.actionItems[i] !== actionPlaceholder && screen.actionItems[i].icon?.name !== "system-hibernate") {
                items.push(screen.actionItems[i]);
            }
        }
        for (const item of items) {
            // Other… and List Users change how to log in; the rest are power.
            item.parent = item.icon?.name.startsWith("system-user") ? loginActions : actionRow;
        }
        if (screen.actionItems.length === 0) {
            screen.actionItems = [actionPlaceholder];
        }
    }

    // The fields, the login button and the session list get the BigLinux
    // shapes; the buttons inside a field (show password) only follow its color.
    function restyle() {
        // Collected first: restyling adds controls of its own to the same
        // layouts, and the decoration's buttons are not Plasma's.
        const fields = [], combos = [], buttons = [], notices = [];
        const collect = item => {
            for (const child of item.children) {
                if (child === decoration) {
                    continue;
                }
                if (child instanceof T.TextField) {
                    fields.push(child);
                } else if (child instanceof T.ComboBox) {
                    combos.push(child);
                } else if (child instanceof T.Label && child.font.italic) {
                    notices.push(child);
                } else {
                    if (child instanceof T.Button) {
                        buttons.push(child);
                    }
                    collect(child);
                }
            }
        };
        collect(screen);

        for (const field of fields) {
            field.background = fieldBackground.createObject(field);
            field.color = Kirigami.Theme.textColor;
            field.placeholderTextColor = Qt.alpha(Kirigami.Theme.textColor, 0.6);
            field.leftPadding = Kirigami.Units.iconSizes.small + Kirigami.Units.largeSpacing * 2;
            field.topPadding = Kirigami.Units.largeSpacing;
            field.bottomPadding = Kirigami.Units.largeSpacing;
            // The one thing to do on this screen: the largest control in the form.
            field.implicitHeight = Kirigami.Units.gridUnit * 2.5;
            fieldIcon.createObject(field, {
                source: field.echoMode === TextInput.Password ? "object-locked-symbolic" : "user-symbolic"
            });
            recolorIcons(field);
        }
        for (const button of buttons) {
            button.background = loginButtonBackground.createObject(button);
            // The keycap draws its own legend.
            button.contentItem = null;
        }
        for (const label of notices) {
            label.font.italic = false;
            label.font.weight = Font.DemiBold;
            // Room for the pill inside the label, kept while it is empty so the
            // form does not jump when a notice appears.
            label.topPadding = Kirigami.Units.smallSpacing;
            label.bottomPadding = Kirigami.Units.smallSpacing;
            noticeDecoration.createObject(label);
        }
        for (const combo of combos) {
            // Plasma's list holds every session, System Recovery among
            // them; ours holds the desktops only and shows when there is a
            // choice to make.
            combo.visible = false;
            const selector = sessionSelector.createObject(combo.parent);
            selector.background = selectorBackground.createObject(selector);
            selector.leftPadding = Kirigami.Units.largeSpacing;
            // Plasma's ComboBox reads its padding from the background's margins,
            // which this background does not have.
            selector.rightPadding = Kirigami.Units.iconSizes.small + Kirigami.Units.largeSpacing * 2;
            selector.topPadding = Kirigami.Units.smallSpacing * 2;
            selector.bottomPadding = Kirigami.Units.smallSpacing * 2;
            const password = fields.find(field => field.echoMode === TextInput.Password);
            screen.passwordField = password ?? null;
            if (password?.parent.parent === combo.parent) {
                selector.fieldCenter = Qt.binding(() => password.parent.x + password.x + password.width / 2);
            }
            repairBanner.createObject(combo.parent);
            screen.formColumn = combo.parent;
        }
    }

    // The selected user stands out: a larger face with an accent ring, the
    // others smaller and dimmer. The delegates are Plasma's, styled as the
    // list creates them.
    property var styledUsers: []
    function styleUsers() {
        for (const delegate of userList.contentItem.children) {
            if (delegate.isCurrent === undefined || styledUsers.includes(delegate)) {
                continue;
            }
            styledUsers.push(delegate);
            delegate.faceSize = Qt.binding(() => delegate.isCurrent ? Kirigami.Units.gridUnit * 7 : Kirigami.Units.gridUnit * 5.5);
            delegate.opacity = Qt.binding(() => delegate.isCurrent ? 1 : 0.6);
            userRing.createObject(delegate);
            // Plasma aligns the faces at the top, which leaves the names on two
            // lines; the faces are centered on the selected one's and the
            // names share one line.
            const face = delegate.children.find(child => child.children[0] instanceof Image);
            const lift = () => (Kirigami.Units.gridUnit * 7 - face.height) / 2;
            for (const child of delegate.children) {
                if (child === face || child instanceof ShaderEffect) {
                    child.anchors.topMargin = Qt.binding(lift);
                } else if (child instanceof T.Label) {
                    // The face is lowered by lift() and smaller by twice it.
                    child.anchors.topMargin = Qt.binding(() => Kirigami.Units.gridUnit + lift());
                }
            }
        }
    }
    readonly property Connections userListWatch: Connections {
        target: screen.userList.contentItem
        function onChildrenChanged() { Qt.callLater(screen.styleUsers); }
    }

    // The stack stays opaque and its screens fade themselves. Plasma's footer
    // is the stack's sibling and stays on the idle screen; it follows the
    // current screen's fade. Its on-screen keyboard button gives way to the
    // card's; the layout switcher and battery stay.
    property Item footer: null
    function takeOverFade() {
        const view = QQC2.StackView.view;
        if (!view) {
            return;
        }
        view.opacity = 1;
        for (const child of view.parent?.children ?? []) {
            if (child.oskActivated !== undefined) {
                footer = child;
                child.opacity = Qt.binding(() => view.currentItem?.opacity ?? 1);
                for (const button of child.children) {
                    if (button.icon?.name.startsWith("input-keyboard-virtual")) {
                        button.visible = false;
                    }
                }
            }
        }
    }

    function recolorIcons(item) {
        for (const child of item.children) {
            if (child instanceof T.AbstractButton) {
                child.icon.color = Kirigami.Theme.textColor;
            }
            recolorIcons(child);
        }
    }

    Component.onCompleted: {
        readSessions();
        Qt.callLater(restyle);
        // The user list spans the screen; it scrolls within the card instead.
        userList.clip = true;
        Qt.callLater(styleUsers);
        // Room for the selected user's ring above and a two-line name below.
        userList.topMargin = Kirigami.Units.smallSpacing * 2;
        userList.implicitHeight = Qt.binding(() => userList.userItemHeight + Kirigami.Units.gridUnit * 2);
        userList.anchors.bottomMargin = Qt.binding(() => screen.gap - Kirigami.Units.gridUnit * 2);
        userList.anchors.leftMargin = Qt.binding(() => (screen.width - screen.userListWidth) / 2);
        userList.anchors.rightMargin = Qt.binding(() => (screen.width - screen.userListWidth) / 2);
        if (cardBlur) {
            PlasmaLogin.BlurScreenBridge.activeWindow = null;
        }
        Qt.callLater(takeOverFade);
        // plasma-login-greeter --check waits for this line.
        console.info("biglinux-login-theme: loaded");
    }
}
