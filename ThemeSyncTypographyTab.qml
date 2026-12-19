import QtQuick
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import qs.Modules.Plugins

Column {
    id: tab

    required property var root

    readonly property real duxScaleFactor: Number(SettingsData.fontScale || 1.0)
    readonly property int duxScalePercent: Math.round(duxScaleFactor * 100)
    readonly property real effectiveScale: root.applyFontScaleValue ? duxScaleFactor : 1.0
    readonly property int effectiveRegularPt: Math.round(root.regularFontSizeValue * effectiveScale)
    readonly property int effectiveMonoPt: Math.round(root.monoFontSizeValue * effectiveScale)
    readonly property int effectiveDocumentPt: Math.round(root.documentFontSizeValue * effectiveScale)
    readonly property int effectiveKdeSmallPt: Math.max(7, effectiveRegularPt - 2)
    readonly property bool duxDisplayFontAvailable: typeof SettingsData.displayFontFamily !== "undefined"
    readonly property string resolvedRegularFamily: (typeof Theme.resolvedFontFamily === "function" ? Theme.resolvedFontFamily(SettingsData.fontFamily) : SettingsData.fontFamily) || "sans-serif"
    readonly property string resolvedMonoFamily: (typeof Theme.resolvedMonoFontFamily === "function" ? Theme.resolvedMonoFontFamily(SettingsData.monoFontFamily) : SettingsData.monoFontFamily) || "monospace"
    readonly property string resolvedDocumentFamily: root.documentFontValue !== "" ? root.documentFontValue : resolvedRegularFamily
    readonly property int previewWeight: root.duxFontWeightAvailable ? Number(SettingsData.fontWeight || Font.Normal) : Font.Normal

    function loadValue() {
        for (let i = 0; i < children.length; i++) {
            if (children[i] && typeof children[i].loadValue === "function")
                children[i].loadValue();
        }
    }

    width: parent ? parent.width : 0
    spacing: Theme.spacingM

    SectionHeader {
        text: "Typography preview & active metrics"
    }

    DButton {
        visible: root.dux22Icons
        text: "Preview fonts in Dux"
        iconName: "text_fields"
        onClicked: PopoutService.openSettingsWithTab("theme_fonts")
    }

    StyledRect {
        width: parent.width
        height: previewColumn.implicitHeight + Theme.spacingL * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh
        border.width: Theme.outlineWidth
        border.color: Theme.outlineMedium

        Column {
            id: previewColumn

            anchors.fill: parent
            anchors.margins: Theme.spacingL
            spacing: Theme.spacingS

            StyledText {
                width: parent.width
                text: "Aa Bb Cc 123 — The quick brown fox jumps over the lazy dog"
                font.family: tab.resolvedRegularFamily
                font.pixelSize: Math.max(11, Math.min(28, Math.round(tab.effectiveRegularPt * 1.33)))
                font.weight: tab.previewWeight
                color: Theme.surfaceText
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                text: "const mono = { family: \"" + (SettingsData.monoFontFamily || "monospace") + "\", size: \"" + tab.effectiveMonoPt + "pt\", hex: 0x1F };"
                font.family: tab.resolvedMonoFamily
                font.pixelSize: Math.max(11, Math.min(28, Math.round(tab.effectiveMonoPt * 1.33)))
                font.weight: tab.previewWeight
                color: Theme.primary
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                text: "Document sample (" + (root.documentFontValue || "follows regular font") + ", " + tab.effectiveDocumentPt + " pt) — long-form reading and document surfaces."
                font.family: tab.resolvedDocumentFamily
                font.pixelSize: Math.max(11, Math.min(26, Math.round(tab.effectiveDocumentPt * 1.33)))
                color: Theme.surfaceVariantText
                elide: Text.ElideRight
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.outline
                opacity: 0.25
            }

            StyledText {
                width: parent.width
                text: "Applied across toolkits: UI " + tab.effectiveRegularPt + " pt (KDE captions " + tab.effectiveKdeSmallPt + " pt) · Monospace " + tab.effectiveMonoPt + " pt · Document " + tab.effectiveDocumentPt + " pt" + (root.applyFontScaleValue ? (" (scaled × " + tab.duxScalePercent + "% Dux scale)") : " (absolute point sizes)")
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                color: Theme.surfaceText
                wrapMode: Text.WordWrap
            }

            StyledText {
                width: parent.width
                text: "Targets: GTK 2/3/4, GNOME/GSettings (interface, monospace, document & titlebar), Qt 5/6 (qt5ct, qt6ct & qtengine), KDE (kdeglobals), Fontconfig, XSettings, and opt-in terminal configs."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }
        }
    }

    SectionHeader {
        text: "Font families & weight (synchronized with Dux Shell)"
    }

    StyledText {
        width: parent.width
        text: "Regular, Monospace, Display, Weight and UI Scale edit Dux Shell's canonical SettingsData properties directly, then Theme Sync propagates families, sizes and weights to Qt (qt5ct, qt6ct, qtengine), KDE, GTK, GSettings, Fontconfig and XSettings."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: regularFamilyTitle.implicitHeight

            StyledText {
                id: regularFamilyTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Regular UI font"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                visible: typeof Theme.defaultFontFamily !== "undefined" && !!Theme.defaultFontFamily && SettingsData.fontFamily !== Theme.defaultFontFamily
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to Dux default (" + (Theme.defaultFontFamily || "sans-serif") + ")"
                onClicked: SettingsData.set("fontFamily", Theme.defaultFontFamily)
            }
        }

        StyledText {
            width: parent.width
            text: "Updates Dux Shell's regular font and propagates to GTK, Qt, KDE, Fontconfig (sans-serif) and XSettings"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: SettingsData.fontFamily
            options: root.installedFonts
            onValueChanged: function(value) {
                if (value && value !== SettingsData.fontFamily)
                    SettingsData.set("fontFamily", value);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: monoFamilyTitle.implicitHeight

            StyledText {
                id: monoFamilyTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Monospace font"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                visible: typeof Theme.defaultMonoFontFamily !== "undefined" && !!Theme.defaultMonoFontFamily && SettingsData.monoFontFamily !== Theme.defaultMonoFontFamily
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to Dux default (" + (Theme.defaultMonoFontFamily || "monospace") + ")"
                onClicked: SettingsData.set("monoFontFamily", Theme.defaultMonoFontFamily)
            }
        }

        StyledText {
            width: parent.width
            text: "Updates Dux Shell's monospace font and propagates to GSettings, Qt (fixed / fontFixed), KDE, Fontconfig (monospace) and terminals"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: SettingsData.monoFontFamily
            options: root.installedMonoFonts
            onValueChanged: function(value) {
                if (value && value !== SettingsData.monoFontFamily)
                    SettingsData.set("monoFontFamily", value);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: "Document font"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Choose an installed family for GNOME document apps and Fontconfig serif, or follow the regular Dux font"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: root.documentFontValue === "" ? "Same as regular font" : root.documentFontValue
            options: ["Same as regular font"].concat(root.installedFonts)
            onValueChanged: function(value) {
                const resolved = (value === "Same as regular font") ? "" : value;
                if (resolved !== root.documentFontValue) {
                    root.documentFontValue = resolved;
                    root.saveValue("documentFontFamily", resolved);
                }
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: tab.duxDisplayFontAvailable

        StyledText {
            text: "Dux display font"
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            width: parent.width
            text: "Headline typeface inside Dux Shell itself (Settings → Wallpaper & colors → Typography). Kept separate from app body text."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DDropdown {
            width: parent.width
            enableFuzzySearch: true
            currentValue: SettingsData.displayFontFamily || "Default Dux display font"
            options: ["Default Dux display font"].concat(root.installedFonts)
            onValueChanged: function(value) {
                const fallback = (typeof Theme.defaultDisplayFontFamily !== "undefined" && Theme.defaultDisplayFontFamily) ? Theme.defaultDisplayFontFamily : "";
                const resolved = (value === "Default Dux display font") ? fallback : value;
                if (resolved !== (SettingsData.displayFontFamily || ""))
                    SettingsData.set("displayFontFamily", resolved);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.duxFontWeightAvailable

        Item {
            width: parent.width
            height: duxFontWeightTitle.implicitHeight

            StyledText {
                id: duxFontWeightTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Font weight"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (Regular / 400)"
                onClicked: {
                    duxFontWeightSlider.value = Font.Normal;
                    SettingsData.set("fontWeight", Font.Normal);
                }
            }
        }

        StyledText {
            width: parent.width
            text: "Dux font weight (100 Thin – 900 Black); converted to Qt's legacy 0–99 scale for qt5ct/qt6ct/kdeglobals and OpenType weight for qtengine."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: duxFontWeightSlider

            width: parent.width
            minimum: Font.Thin
            maximum: Font.Black
            step: 100
            showStops: true
            unit: ""
            wheelEnabled: false
            value: SettingsData.fontWeight
            onSliderDragFinished: function(finalValue) {
                if (finalValue !== SettingsData.fontWeight)
                    SettingsData.set("fontWeight", finalValue);
            }
        }
    }

    SectionHeader {
        text: "Font sizes & Dux scale (GTK, Qt, KDE & monospace)"
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.duxFontScaleAvailable

        Item {
            width: parent.width
            height: duxFontScaleTitle.implicitHeight

            StyledText {
                id: duxFontScaleTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Dux UI font scale"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (100%)"
                onClicked: {
                    duxFontScaleSlider.value = 100;
                    SettingsData.set("fontScale", 1.0);
                }
            }
        }

        StyledText {
            width: parent.width
            text: "Dux shell typography scale (75–150%). Turn on 'Scale app fonts with Dux's font scale' right below so changing Dux's scale also resizes GTK, Qt, KDE and terminal fonts."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: duxFontScaleSlider

            width: parent.width
            minimum: 75
            maximum: 150
            step: 5
            unit: "%"
            wheelEnabled: false
            value: Math.round((SettingsData.fontScale || 1.0) * 100)
            onSliderDragFinished: function(finalValue) {
                SettingsData.set("fontScale", finalValue / 100);
            }
        }
    }

    ToggleSetting {
        settingKey: "applyFontScale"
        label: "Scale app fonts with Dux's font scale"
        description: "Dux's UI scale normally only resizes the shell. With this on, Theme Sync multiplies the three point sizes below by Dux's scale before applying them to GTK, Qt (qt5ct/qt6ct/qtengine), KDE and terminals, rounded to whole points. Off (default) keeps the sliders as exact absolute point sizes."
        defaultValue: false
        onValueChanged: root.applyFontScaleValue = value
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: regularSizeTitle.implicitHeight

            StyledText {
                id: regularSizeTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Regular UI font size"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                anchors.right: resetRegularSizeBtn.left
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                text: "Applied: " + tab.effectiveRegularPt + " pt · KDE small: " + tab.effectiveKdeSmallPt + " pt"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.primary
            }

            DActionButton {
                id: resetRegularSizeBtn

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (11 pt)"
                onClicked: {
                    regularFontSizeSlider.value = 11;
                    root.regularFontSizeValue = 11;
                    root.saveValue("regularFontSize", 11);
                }
            }
        }

        StyledText {
            width: parent.width
            text: "General interface text across GTK 2/3/4, GNOME/GSettings, Qt 5/6 (qt5ct, qt6ct & qtengine), KDE (kdeglobals) and XSettings"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: regularFontSizeSlider

            width: parent.width
            minimum: 7
            maximum: 24
            unit: " pt"
            wheelEnabled: false
            value: root.regularFontSizeValue
            onSliderValueChanged: function(newValue) {
                root.regularFontSizeValue = newValue;
            }
            onSliderDragFinished: function(finalValue) {
                root.saveValue("regularFontSize", finalValue);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: monoSizeTitle.implicitHeight

            StyledText {
                id: monoSizeTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Monospace font size"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                anchors.right: resetMonoSizeBtn.left
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                text: "Applied: " + tab.effectiveMonoPt + " pt"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.primary
            }

            DActionButton {
                id: resetMonoSizeBtn

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (12 pt)"
                onClicked: {
                    monoFontSizeSlider.value = 12;
                    root.monoFontSizeValue = 12;
                    root.saveValue("monoFontSize", 12);
                }
            }
        }

        StyledText {
            width: parent.width
            text: "Fixed-width / code text across GNOME/GSettings (monospace-font-name), Qt 5/6 (qt5ct/qt6ct fixed & qtengine fontFixed), KDE (kdeglobals fixed) and opt-in terminal emulators"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: monoFontSizeSlider

            width: parent.width
            minimum: 7
            maximum: 24
            unit: " pt"
            wheelEnabled: false
            value: root.monoFontSizeValue
            onSliderValueChanged: function(newValue) {
                root.monoFontSizeValue = newValue;
            }
            onSliderDragFinished: function(finalValue) {
                root.saveValue("monoFontSize", finalValue);
            }
        }
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: documentSizeTitle.implicitHeight

            StyledText {
                id: documentSizeTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Document font size"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                anchors.right: resetDocumentSizeBtn.left
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                text: "Applied: " + tab.effectiveDocumentPt + " pt"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.primary
            }

            DActionButton {
                id: resetDocumentSizeBtn

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (11 pt)"
                onClicked: {
                    documentFontSizeSlider.value = 11;
                    root.documentFontSizeValue = 11;
                    root.saveValue("documentFontSize", 11);
                }
            }
        }

        StyledText {
            width: parent.width
            text: "Document-oriented GNOME applications (org.gnome.desktop.interface document-font-name)"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: documentFontSizeSlider

            width: parent.width
            minimum: 7
            maximum: 24
            unit: " pt"
            wheelEnabled: false
            value: root.documentFontSizeValue
            onSliderValueChanged: function(newValue) {
                root.documentFontSizeValue = newValue;
            }
            onSliderDragFinished: function(finalValue) {
                root.saveValue("documentFontSize", finalValue);
            }
        }
    }

    SectionHeader {
        text: "Terminal emulators"
    }

    ToggleSetting {
        settingKey: "syncTerminalFonts"
        label: "Synchronize terminal fonts"
        description: "Terminals read their own config, not GTK/Qt, so the monospace font never reaches them otherwise. When on, the plugin writes a font include per terminal in ~/.config/dms-theme-sync/ (kitty.conf, alacritty.toml, ghostty.conf) using the Dux monospace font and size. Opt-in: reference each file from your terminal config once — kitty: include ~/.config/dms-theme-sync/kitty.conf · ghostty: config-file = ~/.config/dms-theme-sync/ghostty.conf · alacritty: add it to [general] import. Each generated file also prints its exact reference line in its header."
        defaultValue: false
    }

    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
