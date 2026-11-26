/*
    SPDX-FileCopyrightText: 2026 BigLinux

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import "file:///usr/lib/qt6/qml/org/kde/breeze/components" as Breeze

// The login screen draws this clock under the user list, where the card would
// cover it; SessionManagementScreen shows its own inside the card instead.
Breeze.Clock {
    opacity: 0
}
