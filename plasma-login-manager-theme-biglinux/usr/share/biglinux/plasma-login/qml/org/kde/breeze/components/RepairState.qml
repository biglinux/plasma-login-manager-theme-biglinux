/*
    SPDX-FileCopyrightText: 2026 BigLinux

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma Singleton

import QtQml

// Repair mode, once per greeter: each screen, and the Other… page, has its own
// SessionManagementScreen, but they all choose through one session index.
QtObject {
    property bool active: false
    // The desktop session to log in to when Repair is left, and to remember
    // for the next login.
    property int sessionBefore: -1
}
