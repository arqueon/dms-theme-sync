import QtQuick
import qs.Common

// Dux 2.2 owns discovery, installation and generation. Query it only while
// the tab is open. A profile or mode switch invalidates all older replies.
QtObject {
    id: packs

    required property bool active
    required property string themeName
    required property string mode
    property string generation: ""
    property var generatedPreviews: []
    property int revision: 0
    property var generator: null
    property var folders: null
    property var library: ({})
    readonly property bool generatorReady: generator?.code === "self-colored"
    readonly property bool canRecolor: !!folders?.supported && Theme.matugenAvailable
    readonly property var styles: offers("app-style-glass") ? ["color", "tinted", "themed", "monochrome", "glass"] : ["color", "tinted", "themed", "monochrome"]
    readonly property var finishes: offers("highlight") ? ["flat", "shaded", "highlight", "both"] : ["flat", "shaded"]
    readonly property bool strengthAvailable: offers("finish-strength") && (SettingsData.iconFinish !== "flat" || SettingsData.iconAppStyle === "glass")

    function offers(option) {
        return Array.isArray(generator?.options) && generator.options.includes(option);
    }

    function previews(name, cursor) {
        const entries = cursor ? library.cursors : library.themes;
        if (!cursor && name === "dux-icons")
            return generatedPreviews;
        const pack = Array.isArray(entries) ? entries.find(entry => entry.name === name) : null;
        const sources = cursor ? pack?.cursors : pack?.icons;
        const prefix = cursor ? "data:image/png;base64," : "/";
        return Array.isArray(sources) ? sources.filter(path => typeof path === "string" && path.startsWith(prefix)) : [];
    }

    function query(args, callback) {
        const ticket = revision;
        Proc.runCommand(null, [Proc.dmsBin].concat(args, ["--state-dir", Theme.stateDir]), (output, code) => {
            if (ticket !== packs.revision || !packs.active)
                return;
            let result = null;
            try {
                if (code === 0)
                    result = JSON.parse(output);
            } catch (error) {}
            callback(result);
        }, 0, 10000, packs);
    }

    function probe(name, callback) {
        query(["matugen", "icon-folders", "--probe", "--icon-theme", name, "--mode", mode], result => {
            callback(typeof result?.supported === "boolean" ? result : {
                supported: false, code: "error", reason: "Dux could not check this icon pack. Refresh to retry."
            });
        });
    }

    function refresh() {
        ++revision;
        folders = null;
        generatedPreviews = [];
        if (!active) {
            library = {};
            return;
        }
        Qt.callLater(load);
    }

    function load() {
        if (!active)
            return;
        // "supported" concerns folder recoloring. Dux Icons returns false
        // with "self-colored" even when its own generator is fully working.
        probe("dux-icons", result => packs.generator = result);
        if (themeName && themeName !== "System Default" && themeName !== "dux-icons")
            probe(themeName.replace(/-DankFolders$/, ""), result => packs.folders = result);
        query(["icon-theme", "list"], result => packs.library = result || {});
        // Dux 2.2.0's library can return inherited Adwaita art even for a
        // complete Dux Icons generation. Show only files from this build.
        const state = SettingsData.iconFolderState;
        if (themeName !== "dux-icons" || state?.base !== themeName ||
                !/^dux-icons-dms-[0-9a-f]{8}$/.test(generation) || typeof state.dir !== "string" ||
                !state.dir.startsWith("/") || !state.dir.endsWith("/" + generation))
            return;
        const ticket = revision;
        const samples = ["apps/dev.duxlabs.shell", "apps/dev.duxlabs.files", "apps/dev.duxlabs.shell.settings",
            "apps/utilities-terminal", "apps/firefox", "places/folder", "places/user-home",
            "mimetypes/application-pdf", "mimetypes/text-x-generic", "mimetypes/image-x-generic"];
        const paths = samples.map(name => state.dir + "/scalable/" + name + ".svg");
        Proc.runCommand(null, ["sh", "-c", 'for f do [ ! -f "$f" ] || printf "%s\\n" "$f"; done', "preview"].concat(paths), output => {
            if (ticket === packs.revision && packs.active)
                packs.generatedPreviews = output.split("\n").filter(path => paths.includes(path));
        }, 0, 3000, packs);
    }

    onActiveChanged: refresh()
    onThemeNameChanged: refresh()
    onModeChanged: refresh()
    onGenerationChanged: refresh()
    Component.onCompleted: refresh()
}
