/*
    SPDX-License-Identifier: LGPL-2.1-only OR LGPL-3.0-only OR LicenseRef-KDE-Accepted-LGPL
    SPDX-FileCopyrightText: 2025 David Redondo <kde@david-redondo.de>
*/


import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kquickcontrols as KQC
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.ki18n

PortalDialog {

    id: root

    required property string app
    required property string component
    required property var newShortcuts
    required property var returningShortcuts

    iconName: "preferences-desktop-keyboard-shortcut"
    title: KI18n.i18nc("@title:window", "Global Shortcuts Requested")
    mainText: {
        const count = newShortcuts.rowCount()
        if (app === "") {
            return  KI18n.i18ncp("@info", "An unidentifiable application wants to register the following shortcut.", "An unidentifiable application wants to register the following %1 shortcuts.", count)
        }
        return KI18n.i18ncp("@info %2 is the name of the application", "%2 wants to register the following shortcut:", "%2 wants to register the following %1 shortcuts:", count, app)
    }
    subtitle: app === ""
        ? KI18n.i18ncp("@info:usagetip", "Only allow if you know which application made the request.")
        : ""
    scrollable: true
    contentPadding: false

    width: Kirigami.Units.gridUnit * 28
    height: Kirigami.Units.gridUnit * 30

    ColumnLayout {
        spacing: 0

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: contentHeight
            model: root.newShortcuts
            delegate: QQC2.ItemDelegate {
                id: delegate
                required property var model
                width: ListView.view.width
                hoverEnabled: false
                down: false
                contentItem: ColumnLayout {
                    RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Kirigami.TitleSubtitle {
                            Layout.fillWidth: true
                            title: delegate.model.display
                            font: delegate.font
                        }
                        Kirigami.Icon {
                            id: conflictIcon
                            visible: delegate.model.globalConflict || delegate.model.standardConflict || delegate.model.internalConflict
                            source: "data-warning"
                            QQC2.ToolTip.text:  delegate.model.conflictText ?? ""
                            QQC2.ToolTip.visible: hoverHandler.hovered
                            HoverHandler {
                                id: hoverHandler
                            }
                        }
                        KQC.KeySequenceItem {
                            id: keySequenceItem
                            Layout.alignment: Qt.AlignRight
                            patterns: delegate.model.momentary
                                ? (KQC.ShortcutPattern.Modifier | KQC.ShortcutPattern.ModifierAndKey | KQC.ShortcutPattern.Key)
                                : (KQC.ShortcutPattern.Modifier | KQC.ShortcutPattern.ModifierAndKey)
                            showCancelButton: true
                            keySequence: delegate.model.keySequence
                            onKeySequenceModified: {
                                delegate.model.keySequence = keySequence
                            }
                        }
                    }
                    QQC2.CheckBox {
                        Layout.fillWidth: true
                        visible: delegate.model.passThroughKeyEventAllowed
                        text: KI18n.i18nc("@option:check", "In addition, let the system handle the key press as usual")
                        checked: delegate.model.passThroughKeyEvent
                        onToggled: {
                            delegate.model.passThroughKeyEvent = checked
                        }
                    }
                }
            }
        }
        QQC2.Button {
            parent: root.dialogButtonBox
            QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.HelpRole
            visible: root.returningShortcuts.length != 0
            icon.name: "systemsettings"
            text: KI18n.i18nc("@action:button", "See Other Shortcuts…")
            QQC2.ToolTip.text: KI18n.i18nc("@info:tooltip", "View other shortcuts registered by this application")
            QQC2.ToolTip.visible: hovered
            onClicked: KCMUtils.KCMLauncher.openSystemSettings("kcm_keys", root.component)
        }
        Binding {
            delayed: true
            target: root.dialogButtonBox.standardButton(QQC2.DialogButtonBox.Ok)
            value: !(root.newShortcuts.hasGlobalConflict || root.newShortcuts.hasInternalConflict)
            property: "enabled"
        }
    }
}

