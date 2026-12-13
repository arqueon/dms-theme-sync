import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services

Column {
    id: tab

    required property var root

    function loadValue() {
        for (let i = 0; i < children.length; i++) {
            if (children[i] && typeof children[i].loadValue === "function")
                children[i].loadValue();
        }
    }

    width: parent ? parent.width : 0
    spacing: Theme.spacingM

    SectionHeader {
        text: "Synchronization and backups"
    }

    ToggleSetting {
        settingKey: "autoSync"
        label: "Auto-apply to applications"
        description: "Propagate Dux appearance changes (theme, light/dark, fonts, icons, cursor) to GTK, Qt and KDE apps automatically. When off, changes apply only with 'Apply now' below."
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "backupEnabled"
        label: "Back up before applying"
        description: "Before changing theme state, snapshot managed files, compositor includes, the Kvantum selection and generated theme, color schemes, Flatpak overrides, GSettings and the runtime environment. A paired Kvantum theme shadow may also be changed; that dynamically named directory is not included in snapshots. If the snapshot fails, synchronization is aborted."
        defaultValue: true
    }

    StyledText {
        width: parent.width
        text: "Each successful apply reports the snapshot ID and an exact restore command. Restoring returns the captured files and settings, then disables automatic synchronization so the recovered state is not overwritten immediately."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    Column {
        width: parent.width
        spacing: Theme.spacingS

        Item {
            width: parent.width
            height: retentionTitle.implicitHeight

            StyledText {
                id: retentionTitle

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Backups to retain"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            DActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "restart_alt"
                tooltipText: "Reset to default (10)"
                onClicked: {
                    backupRetentionSlider.value = 10;
                    root.backupRetentionValue = 10;
                    root.saveValue("backupRetention", 10);
                }
            }

        }

        StyledText {
            width: parent.width
            text: "Keeps this many unnamed snapshots and, separately, the newest Dux .Xresources.backup files. Named snapshots stay pinned. Cursor-file copies are cleaned at plugin startup and every minute, even when automatic theme sync or snapshots are off. To preserve one outside rotation, rename it with a nonnumeric suffix."
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
        }

        DSlider {
            id: backupRetentionSlider

            width: parent.width
            minimum: 1
            maximum: 30
            unit: ""
            wheelEnabled: false
            value: root.backupRetentionValue
            onSliderValueChanged: function(newValue) {
                root.backupRetentionValue = newValue;
            }
            onSliderDragFinished: function(finalValue) {
                root.saveValue("backupRetention", finalValue);
            }
        }

    }

    StyledRect {
        width: parent.width
        height: actionColumn.implicitHeight + Theme.spacingL * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh

        Column {
            id: actionColumn

            anchors.fill: parent
            anchors.margins: Theme.spacingL
            spacing: Theme.spacingM

            DButton {
                text: "Apply now"
                iconName: "sync"
                onClicked: {
                    root.snapshotActionStatus = "Apply scheduled. With backups enabled, no theme file changes until the pre-apply snapshot succeeds.";
                    Quickshell.execDetached(["dms", "ipc", "call", "dmsThemeSync", "apply"]);
                }
            }

            StyledText {
                width: parent.width
                text: "Restore a backup"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                width: parent.width
                text: root.snapshots.length > 0 ? "Pick a snapshot and restore it. Restoring disables auto-apply first so the recovered state is not immediately overwritten. Unnamed snapshots rotate away when the retention limit is reached — give a name (📌) to any configuration you cannot afford to lose." : "No backups yet. Create one below or apply with backups enabled."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

            Row {
                width: parent.width
                spacing: Theme.spacingM

                DDropdown {
                    width: parent.width - restoreButton.width - refreshButton.width - Theme.spacingM * 2
                    enableFuzzySearch: true
                    emptyText: "No backups"
                    currentValue: root.selectedSnapshot ? root.formatSnapshot(root.selectedSnapshot) : ""
                    options: root.snapshotLabels
                    onValueChanged: function(value) {
                        root.selectedSnapshot = root.snapshotForLabel(value);
                    }
                }

                DButton {
                    id: restoreButton

                    text: "Restore"
                    iconName: "restore"
                    enabled: root.selectedSnapshot !== ""
                    onClicked: {
                        root.snapshotActionStatus = "Restore scheduled for " + root.selectedSnapshot + ". Automatic synchronization will be disabled.";
                        Quickshell.execDetached(["dms", "ipc", "call", "dmsThemeSync", "restore", root.selectedSnapshot]);
                    }
                }

                DActionButton {
                    id: refreshButton

                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "refresh"
                    tooltipText: "Refresh list"
                    onClicked: root.refreshSnapshots()
                }

            }

            StyledText {
                width: parent.width
                text: "Name & pin"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                width: parent.width
                text: "A named snapshot (📌) is pinned: retention never rotates it away. Type a name, then either pin the snapshot selected above or take a new named backup. Pinning with the field empty unpins the selected one."
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

            DTextField {
                id: snapshotNameField

                width: parent.width
                placeholderText: "Snapshot name, e.g. \"known good — before experiments\""
            }

            Row {
                width: parent.width
                spacing: Theme.spacingM

                DButton {
                    id: pinButton

                    text: snapshotNameField.text ? "Pin selected" : "Unpin selected"
                    iconName: "push_pin"
                    enabled: root.selectedSnapshot !== "" && !snapshotActionProcess.running
                    onClicked: {
                        root.snapshotActionStatus = snapshotNameField.text ? "Pinning selected snapshot…" : "Unpinning selected snapshot…";
                        snapshotActionProcess.command = ["bash", root.snapshotHelper(), "name", "--snapshot", root.selectedSnapshot, "--name", snapshotNameField.text];
                        snapshotActionProcess.running = true;
                    }
                }

                DButton {
                    id: backupNowButton

                    text: snapshotNameField.text ? "Back up now (pinned)" : "Back up now"
                    iconName: "backup"
                    enabled: !snapshotActionProcess.running
                    onClicked: {
                        root.snapshotActionStatus = "Creating snapshot before any further changes…";
                        let cmd = ["bash", root.snapshotHelper(), "backup", "--retention", String(root.backupRetentionValue), "--label", "manual"];
                        if (snapshotNameField.text)
                            cmd = cmd.concat(["--name", snapshotNameField.text]);

                        snapshotActionProcess.command = cmd;
                        snapshotActionProcess.running = true;
                    }
                }

            }

            // Straight to the script, not through the daemon's IPC: the daemon
            // serialises snapshot actions behind its apply gate and answers
            // "busy" — which a button click has no way to show — and its IPC
            // registration does not survive plugin reloads. Naming is a one-line
            // metadata write; running it here keeps the click always effective
            // and lets the list refresh the moment it finishes.
            Process {
                id: snapshotActionProcess

                running: false
                onExited: function(exitCode) {
                    const output = ((snapshotActionStdout.text || "") + (snapshotActionStderr.text || "")).trim();
                    if (exitCode === 0) {
                        if (output.indexOf("BACKUP_CREATED:") === 0) {
                            const id = output.substring("BACKUP_CREATED:".length).split("\n")[0];
                            root.snapshotActionStatus = "Backup created: " + id + ". Restore it with: dms ipc call dmsThemeSync restore " + id;
                        } else if (output.indexOf("SNAPSHOT_NAMED:") === 0) {
                            root.snapshotActionStatus = "Snapshot name updated. Named snapshots marked 📌 are excluded from rotation.";
                        } else {
                            root.snapshotActionStatus = output || "Snapshot action completed.";
                        }
                    } else {
                        root.snapshotActionStatus = "Snapshot action failed: " + (output || "unknown error");
                    }
                    root.refreshSnapshots();
                }

                stdout: StdioCollector {
                    id: snapshotActionStdout
                }

                stderr: StdioCollector {
                    id: snapshotActionStderr
                }

            }

            StyledText {
                width: parent.width
                visible: root.snapshotActionStatus !== ""
                text: root.snapshotActionStatus
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                wrapMode: Text.WordWrap
            }

            StyledText {
                width: parent.width
                text: "Stored under ~/.local/state/dms/plugins/dmsThemeSync/backups (older Dux: ~/.local/state/DankMaterialShell, kept as a symlink).\nList: scripts/theme-snapshot.sh list\nRestore selected: dms ipc call dmsThemeSync restore " + (root.selectedSnapshot || "SNAPSHOT_ID") + "\nRestore latest: dms ipc call dmsThemeSync restoreLatest"
                font.pixelSize: Theme.fontSizeSmall
                font.family: "monospace"
                color: Theme.surfaceVariantText
                wrapMode: Text.WordWrap
            }

        }

    }


    component SectionHeader: StyledText {
        width: parent ? parent.width : 0
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Bold
        color: Theme.primary
    }
}
