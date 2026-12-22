// SPDX-License-Identifier: LGPL-2.0-or-later
// SPDX-FileCopyrightText: 2021 Aleix Pol Gonzalez <aleixpol@kde.org>
// SPDX-FileCopyrightText: 2025 Harald Sitter <sitter@kde.org>

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

Kirigami.CardsLayout {
    id: root

    required property ScreenChooserDialogTemplate dialog
    required property var model

    readonly property alias view: repeater

    uniformCellWidths: true
    visible: view.count > 0

    Repeater {
        id: repeater

        model: root.model

        PipeWireDelegate {
            id: delegate

            required property int index
            required property var model

            function selectAndAccept(): void {
                root.dialog.clearSelection()
                repeater.model.setData(repeater.model.index(model.row, 0), Qt.Checked, Qt.CheckStateRole)
                root.dialog.dialogButtonBox.accepted()
            }

            checkable: root.dialog.multiple
            itemName : model.display ?? ""
            iconSource : model.decoration ?? ""
            itemDescription : model.description ?? ""
            synthetic: model.isSynthetic ?? false
            exclusive: false
            autoExclusive: exclusive
            checked: model.checked === Qt.Checked
            showResolutionPicker: model.uniqueId === "Virtual"
            objectSerial: waylandItem.objectSerial
            wallpaperObjectSerial: wallpaperScreencastingRequest.objectSerial
            syntheticCount: {
                let model = repeater.model.sourceModel
                if (model instanceof OutputsModel) {
                    return (model as OutputsModel).syntheticCount
                }
                return 0
            }
            isOutput: repeater.model.sourceModel instanceof OutputsModel
            geometry: model.geometry ?? Qt.rect(0, 0, 0, 0)

            activeFocusOnTab: true
            highlighted: activeFocus

            Binding {
                when: delegate.showResolutionPicker
                root.dialog.virtualScreenResolution: delegate.pickedResolution
            }

            Accessible.role: root.dialog.multiple ? Accessible.CheckBox : Accessible.Button

            TaskManager.ScreencastingRequest {
                id: waylandItem
                outputName: delegate.model.name
                uuid: delegate.model.Uuid
            }

            TaskManager.ScreencastingRequest {
                id: wallpaperScreencastingRequest
                uuid: delegate.isOutput ? delegate.model.wallpaperWindowUuid ?? "" : ""
            }

            // Only active if this is a multi-select dialog
            onToggled: {
                const to = model.checked !== Qt.Checked ? Qt.Checked : Qt.Unchecked;
                repeater.model.setData(repeater.model.index(model.row, 0), to, Qt.CheckStateRole)
            }

            // If this is isn't a multi-select dialog, accept on click
            // since the cards are functioning as buttons
            onClicked: {
                if (!root.dialog.multiple) {
                    selectAndAccept()
                }
            }

            // If this is a multi-select dialog, let people choose just
            // one thing quickly by double-clicking
            onDoubleClicked: {
                if (root.dialog.multiple) {
                    selectAndAccept()
                }
            }

            Layout.columnSpan: {
                const defaultSpan = 1

                if (index !== 0) {
                    return defaultSpan
                }

                let model = repeater.model.sourceModel as OutputsModel
                if (!model) { // not an output
                    return defaultSpan
                }

                let evenOutputs = model.outputCount % 2 === 0
                return !evenOutputs ? 2 : defaultSpan
            }
        }
    }
}
