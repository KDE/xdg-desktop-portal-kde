// SPDX-License-Identifier: LGPL-2.0-or-later
// SPDX-FileCopyrightText: 2022 Aleix Pol Gonzalez <aleixpol@kde.org>
// SPDX-FileCopyrightText: 2025-2026 Harald Sitter <sitter@kde.org>

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TaskManager
import org.kde.kitemmodels as ItemModels
import org.kde.ki18n

Kirigami.AbstractCard {
    id: root

    required property string itemName
    required property var iconSource
    required property string itemDescription
    // Whether or not this is a synthetic "fake" output (e.g. an action to create a region)
    required property bool synthetic
    // should be uin64 but is not supported in qml
    required property var objectSerial
    required property bool exclusive
    /*! The count of synthetic outputs in the model this delegate belongs to */
    required property int syntheticCount
    /*! PipeWire object serial for this output's wallpaper window */
    required property var wallpaperObjectSerial
    /*! Whether this delegate is presenting an output (i.e. screen) rather than a window */
    required property bool isOutput
    /*! The geometry of the output or window. Primarily for mapping tasks to outputs. */
    required property rect geometry
    /*! Whether show a resolution picker, only applies ot synthetic items */
    required property bool showResolutionPicker
    property size pickedResolution: showResolutionPicker ? resolutionCombobox.currentValue : Qt.size(-1, -1)

    function selectAndAccept(): void {
        // To be implemented by the user of the delegate. Depends entirely on context (dialog, model, etc).
        throw "Not implemented"
    }

    Accessible.name: itemName
    hoverEnabled: true
    showClickFeedback: true

    Component {
        id: checkboxComponent
        QQC2.CheckBox {
            checked: root.checked
            onToggled: {
                root.checked = checked
                root.toggled()
            }
        }
    }

    Component {
        id: radioComponent
        QQC2.RadioButton {
            checked: root.checked
            onToggled: {
                root.checked = checked
                root.toggled()
            }
        }
    }

    property Component selectorComponent: exclusive ? radioComponent : checkboxComponent

    Component {
        id: outputBackgroundComponent

        Item {
            id: wallpaperBackground

            layer.enabled: true
            layer.smooth: true
            layer.effect: Kirigami.ShadowedTexture {
                width: wallpaperBackground.width
                height: wallpaperBackground.height
                color: "transparent"
                radius: Kirigami.Units.cornerRadius
                shadow.size: 1
                border.color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, Kirigami.Theme.frameContrast)
                border.width: 1
            }

            Rectangle {
                anchors.fill: parent
                radius: Kirigami.Units.cornerRadius
                color: Kirigami.Theme.backgroundColor
            }

            PipeWire.PipeWireSourceItem {
                id: wallpaperSourceItem

                readonly property bool hasStreamSize: streamSize.width > 0 && streamSize.height > 0
                readonly property real scaleToFill: hasStreamSize
                    ? Math.max(parent.width / streamSize.width, parent.height / streamSize.height)
                    : 1

                anchors.centerIn: parent
                width: hasStreamSize ? streamSize.width * scaleToFill : parent.width
                height: hasStreamSize ? streamSize.height * scaleToFill : parent.height
                objectSerial: root.wallpaperObjectSerial

                opacity: {
                    if (root.checked) {
                        return 0.40
                    }
                    if (root.hovered) {
                        return 0.30
                    }
                    return 0.20
                }

                layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software && ready
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blur: 1.0
                    blurMax: 32
                }
            }
        }
    }

    header: GridLayout {
        columnSpacing: Kirigami.Units.smallSpacing
        rowSpacing: 0
        columns: 3

        Kirigami.Icon {
            implicitWidth: Kirigami.Units.iconSizes.sizeForLabels
            implicitHeight: implicitWidth
            source: root.iconSource
        }
        QQC2.Label {
            font.bold: true
            elide: Text.ElideRight
            text: root.itemName
            Layout.fillWidth: true
        }
        Loader {
            active: root.checkable
            sourceComponent: root.selectorComponent
        }

        Item { // spacer
            visible: descriptionLabel.visible
        }
        QQC2.Label {
            id: descriptionLabel
            Layout.columnSpan: 2
            Layout.fillWidth: true
            text: root.itemDescription
            wrapMode: Text.Wrap
            visible: text.length > 0
            opacity: 0.75 // in lieu of a semantic subtitle color
        }

        Item { // spacer
            visible: resolutionPicker.visible
        }

        RowLayout {
            id: resolutionPicker

            visible: root.synthetic && root.showResolutionPicker
            Layout.columnSpan: 2
            spacing: Kirigami.Units.smallSpacing

            QQC2.Label {
                id: resolutionLabel
                text: KI18n.i18nc("@label:listbox size of a screen, width($1) x height($2", "Resolution:")
                opacity: 0.75  // in lieu of a semantic subtitle color
            }
            QQC2.ComboBox {
                id: resolutionCombobox
                // we want to shrink the combobox a bit but not make it look supersquished with no padding at all
                bottomPadding: 1
                topPadding: 1
                implicitHeight: contentItem.contentHeight + topPadding + bottomPadding

                currentValue: Qt.size(1920, 1080)

                valueRole: "value"
                textRole: "text"
                model: [
                    /* 4:3 (1.33) */
                    Qt.size(1600, 1200),
                    /* 5:4 (1.25) */
                    Qt.size(1280, 1024),
                    Qt.size(1024, 768),
                    /* 16:10 (1.6) */
                    Qt.size(2560, 1600),
                    Qt.size(1920, 1200),
                    Qt.size(1280, 800),
                    /* 16:9 (1.77) */
                    Qt.size(5120, 2880),
                    Qt.size(3840, 2160),
                    Qt.size(3200, 1800),
                    Qt.size(2880, 1620),
                    Qt.size(2560, 1440),
                    Qt.size(1920, 1080),
                    Qt.size(1600, 900),
                    Qt.size(1368, 768),
                    Qt.size(1280, 720),
                ].map((size) => ({value: size, text:  KI18n.i18nc("size of a screen, width($1) x height($2)", "%1 × %2", size.width.toString(), size.height.toString())}))
            }
        }
    }

    Component {
        id: preview

        Item {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 8
            Layout.preferredHeight: Kirigami.Units.gridUnit * 8
            Layout.fillWidth: true
            Layout.fillHeight: true

            PipeWire.PipeWireSourceItem {
                id: pipeWireSourceItem
                anchors.fill: parent
                objectSerial: root.objectSerial
            }

            ShaderEffectSource {
                id: textureSource
                sourceItem: pipeWireSourceItem
                sourceRect: pipeWireSourceItem.paintedRect
                hideSource: true
            }

            Kirigami.ShadowedTexture {
                anchors.centerIn: parent
                width: pipeWireSourceItem.paintedRect.width
                height: pipeWireSourceItem.paintedRect.height
                radius: Kirigami.Units.cornerRadius
                shadow.size: 2
                color: Kirigami.Theme.textColor
                border.color: Kirigami.Theme.textColor
                border.width: 0
                source: textureSource
            }

            Kirigami.Icon {
                anchors.fill: parent
                visible: pipeWireSourceItem.objectSerial === 0
                source: root.iconSource
            }
        }
    }

    Component {
        id: outputItem

        ColumnLayout {
            component Tasks: RowLayout {
                id: tasksLayout

                readonly property int cutoff: 4
                readonly property int count: tasksModel.count
                readonly property int hasOverflow: tasksModel.count > cutoff
                readonly property int remainder: Math.max(0, tasksModel.count - cutoff)

                Layout.alignment: Qt.AlignHCenter
                spacing: 0
                implicitHeight: Kirigami.Units.gridUnit

                property TaskManager.TasksModel tasksModel: TaskManager.TasksModel {
                    filterByScreen: true
                    screenGeometry: root.geometry
                    sortMode: TaskManager.TasksModel.SortLastActivated
                }

                Repeater {
                    model: ItemModels.KSortFilterProxyModel {
                        sourceModel: tasksLayout.tasksModel
                        filterRowCallback: row => row < tasksLayout.cutoff
                    }
                    delegate: Kirigami.Icon {
                        required property var decoration
                        implicitHeight: Kirigami.Units.gridUnit
                        width: height
                        source: decoration
                    }
                }

                QQC2.Label {
                    visible: text.length > 0
                    color: Kirigami.Theme.disabledTextColor
                    text: {
                        if (tasksLayout.count === 0) {
                            return KI18n.i18nc("@info:status", "No windows open")
                        }
                        if (!tasksLayout.hasOverflow) {
                            return ""
                        }
                        return KI18n.i18nc("%1 is a number of elided icon entries", "+%1", tasksLayout.remainder)
                    }
                }
            }

            component Heading : Kirigami.Heading {
                level: 2
                wrapMode: Text.Wrap
                elide: Text.ElideMiddle
                verticalAlignment: Text.AlignTop
                horizontalAlignment: Text.AlignHCenter
                maximumLineCount: 2
                lineHeight: lineCount > 1 ? 1.0 : 2.0 // if we only have one line still pretend it is two lines!
                text: KI18n.i18nc("@title %1 refers to a screen name", "Share “%1”", root.itemName)
            }

            component Selector : Loader {
                Layout.alignment: Qt.AlignTop
                active: root.checkable
                sourceComponent: root.selectorComponent
            }

            Layout.fillWidth: true
            Layout.fillHeight: true

            spacing: Kirigami.Units.smallSpacing

            // This is the column presentation of the output delegate.
            Component { // Note that Loader doesn't like proper inline components for some reason
                id: labelsColumn
                ColumnLayout {
                    RowLayout {
                        Layout.fillWidth: true
                        Heading {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Selector {}
                    }
                    Tasks {}
                }
            }

            // This is the row presentation of the output delegate (spanning two columns).
            Component { // Note that Loader doesn't like proper inline components for some reason
                id: labelsRow
                RowLayout {
                    Layout.fillWidth: true
                    Item {
                        Layout.fillWidth: true
                    }
                    Heading {
                        Layout.alignment: Qt.AlignRight
                        maximumLineCount: undefined
                        lineHeight: 1.0 // no need to pretend it is two lines we have plenty of space
                    }
                    Tasks {
                        Layout.alignment: Qt.AlignLeft
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Selector {}
                }
            }

            Loader {
                Layout.fillWidth: true
                sourceComponent: root.Layout.columnSpan > 1 ? labelsRow : labelsColumn
            }

            Loader {
                property Item itemAsItem: item as Item // item confusingly is a QtObject, cast it to Item.

                Layout.preferredWidth: itemAsItem.Layout.preferredWidth
                Layout.preferredHeight: itemAsItem.Layout.preferredHeight
                Layout.fillWidth: itemAsItem.Layout.fillWidth
                Layout.fillHeight: itemAsItem.Layout.fillHeight

                sourceComponent: preview
            }
        }
    }

    // A synthetic delegate has no preview and as such has no contentItem and is smaller than a normal one.
    // Try to squeeze them all in one cell. Should be fine, we scale the others if need be through the uniformity rule.
    // Conversely the big delegates are spanning multiple rows of synthetic delegates.
    Layout.rowSpan: synthetic ? 1 : Math.max(syntheticCount, 1)
    contentItem: {
        if (synthetic) {
            return null
        }
        if (isOutput) {
            header.visible = false
            return outputItem.createObject(null) as Item
        }
        return preview.createObject(null) as Item
    }

    Layout.preferredHeight: contentItem?.Layout?.preferredHeight ?? -1

    Component.onCompleted: {
        // Awkwardly apply a conditional background. By default we want the default impl for the card background
        // for highlighting logic etc. But! When we have a wallpaper stream we want to use that instead.
        // So we store the default background and then conditionally apply one or the other.
        const defaultBackground = background
        background = Qt.binding(function () {
            if (isOutput && !synthetic && wallpaperObjectSerial) {
                return outputBackgroundComponent.createObject(null) as Item
            }
            return defaultBackground
        })
    }
}
