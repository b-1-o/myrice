pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import qs.components
import qs.services

Scope {
    id: root

    property bool opened: false
    property string page: "home"
    property var targetScreen: Quickshell.screens[0]
    property bool wifiOn: false
    property string networkName: ""
    property real brightness: 65
    property string powerProfile: "balanced"
    property bool nightOn: false
    property bool dndOn: false
    property bool caffeineOn: false

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btAvailable: !!adapter
    readonly property bool btOn: adapter ? adapter.enabled : false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool audioReady: !!(sink && sink.audio)
    readonly property int volume: audioReady ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: audioReady ? sink.audio.muted : false
    readonly property var player: {
        const list = Mpris.players.values ?? [];
        return list.find(p => p.isPlaying)
            ?? list.find(p => (p.trackTitle ?? "") !== "")
            ?? list[0] ?? null;
    }
    readonly property string currentTitle: player ? (player.trackTitle || "Unknown track") : "Nothing playing"
    readonly property string currentArtist: player ? (player.trackArtist || player.identity || "Media player idle") : "Idle"
    readonly property string displayUser: Quickshell.env("USER") || "User"
    property string hostName: "CachyOS"
    property string uptimeText: "Session active"

    function chooseScreen() {
        const mon = Hyprland.focusedMonitor;
        const found = mon ? Quickshell.screens.find(s => s.name === mon.name) : null;
        targetScreen = found ?? Quickshell.screens[0];
    }

    function openPage(name) {
        const allowed = ["home", "media", "sound", "display", "system", "network",
                         "bluetooth", "weather", "calendar", "notifications"];
        if (allowed.indexOf(name) < 0) name = "home";
        if (!opened) chooseScreen();
        page = name;
        opened = true;
        refresh();
    }

    function toggle() {
        if (opened) close();
        else openPage("home");
    }

    function close() { opened = false; }

    function refresh() {
        wifiStatus.running = true;
        wifiSsid.running = true;
        brightnessStatus.running = true;
        profileStatus.running = true;
        nightStatus.running = true;
        uptimeFile.reload();
        hostFile.reload();
    }

    function toggleWifi() {
        Quickshell.execDetached(["nmcli", "radio", "wifi", wifiOn ? "off" : "on"]);
        wifiRefresh.restart();
    }

    function toggleBluetooth() {
        if (adapter) BluetoothState.togglePower();
    }

    function setVolume(value) {
        if (!audioReady) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(100, value)) / 100;
    }

    function toggleMute() {
        if (audioReady) sink.audio.muted = !sink.audio.muted;
    }

    function setBrightness(value) {
        brightness = Math.max(1, Math.min(100, Math.round(value)));
        brightnessApply.restart();
    }

    function toggleNight() {
        nightOn = !nightOn;
        Quickshell.execDetached(nightOn ? ["gammastep", "-O", "4800"] : ["gammastep", "-x"]);
    }

    function toggleCaffeine() {
        caffeineOn = !caffeineOn;
        caffeineProcess.running = caffeineOn;
    }

    function setProfile(name) {
        if (["power-saver", "balanced", "performance"].indexOf(name) < 0) return;
        Quickshell.execDetached(["powerprofilesctl", "set", name]);
        powerProfile = name;
    }

    function mediaAction(action) {
        const p = player;
        if (!p) return;
        if (action === "toggle") {
            if (p.canTogglePlaying) p.togglePlaying();
            else if (p.isPlaying && p.canPause) p.pause();
            else if (p.canPlay) p.play();
        } else if (action === "next" && p.canGoNext) p.next();
        else if (action === "previous" && p.canGoPrevious) p.previous();
    }

    function openSettings() {
        Quickshell.execDetached(["qs", "ipc", "call", "settings", "show"]);
    }

    function openPowerMenu() {
        Quickshell.execDetached(["qs", "ipc", "call", "powermenu", "toggle"]);
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void { root.toggle(); }
        function open(): void { root.openPage("home"); }
        function close(): void { root.close(); }
        function view(name: string): void { root.openPage(name); }
    }

    // Keep the existing bar's IPC contract while keeping the Control Center centered.
    IpcHandler {
        target: "sidepanel"
        function toggle(): void { root.toggle(); }
        function open(): void { root.openPage("home"); }
        function control(): void { root.openPage("home"); }
        function network(): void { root.openPage("network"); }
        function bluetooth(): void { root.openPage("bluetooth"); }
        function sound(): void { root.openPage("sound"); }
        function notifications(): void { root.openPage("notifications"); }
        function calendar(): void { root.openPage("calendar"); }
        function weather(): void { root.openPage("weather"); }
        function close(): void { root.close(); }
        function settings(): void { root.openSettings(); }
        function view(name: string): void {
            root.openPage(name === "weather" ? "weather" : name === "calendar" ? "calendar" : "home");
        }
        function toggleAt(screen: string, position: string, along: int, edge: int): void { root.toggle(); }
        function openAt(screen: string, position: string, along: int, edge: int): void { root.openPage("home"); }
        function toggleAtView(screen: string, position: string, along: int, edge: int, view: string): void {
            root.openPage(view === "weather" ? "weather" : "calendar");
        }
    }

    Process {
        id: wifiStatus
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: root.wifiOn = text.trim() === "enabled"; }
    }
    Process {
        id: wifiSsid
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const active = lines.find(line => line.startsWith("yes:"));
                root.networkName = active ? active.slice(4) : "";
            }
        }
    }
    Process {
        id: brightnessStatus
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",");
                if (parts.length >= 4) {
                    const pct = parseInt(parts[3]);
                    if (!isNaN(pct)) root.brightness = pct;
                }
            }
        }
    }
    Process {
        id: profileStatus
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.trim();
                if (value !== "") root.powerProfile = value;
            }
        }
    }
    Process {
        id: nightStatus
        command: ["pgrep", "-x", "gammastep"]
        onExited: code => root.nightOn = code === 0;
    }
    Process {
        id: caffeineProcess
        command: ["systemd-inhibit", "--what=idle:sleep", "--why=MyRice Caffeine", "sleep", "infinity"]
        onExited: root.caffeineOn = false;
    }
    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        printErrors: false
        onLoaded: {
            const seconds = Math.floor(Number(text().trim().split(/\s+/)[0]));
            if (!isFinite(seconds)) return;
            const hours = Math.floor(seconds / 3600);
            const minutes = Math.floor((seconds % 3600) / 60);
            root.uptimeText = hours >= 24
                ? Math.floor(hours / 24) + "d " + (hours % 24) + "h uptime"
                : hours + "h " + minutes + "m uptime";
        }
    }
    FileView {
        id: hostFile
        path: "/etc/hostname"
        printErrors: false
        onLoaded: {
            const value = text().trim();
            if (value !== "") root.hostName = value;
        }
    }
    Timer {
        id: wifiRefresh
        interval: 850
        onTriggered: { wifiStatus.running = true; wifiSsid.running = true; }
    }
    Timer {
        id: brightnessApply
        interval: 70
        onTriggered: Quickshell.execDetached(["brightnessctl", "set", brightness + "%"]);
    }
    Timer {
        id: refreshTimer
        interval: 6000
        repeat: true
        running: root.opened
        onTriggered: root.refresh();
    }
    SystemClock {
        id: clock
        enabled: root.opened
        precision: SystemClock.Minutes
    }
    PwObjectTracker {
        objects: root.opened && root.sink ? [root.sink] : [];
    }

    LazyLoader {
        active: root.opened

        PanelWindow {
            id: win
            screen: root.targetScreen
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            // This reuses the existing Hyprland blur rule for quickshell|sidepanel.
            WlrLayershell.namespace: "sidepanel"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            mask: Region { item: card }
            onActiveChanged: if (!active && root.opened) root.close()

            Rectangle {
                id: card
                width: Math.min(790, win.width - 40)
                height: Math.min(720, win.height - 48)
                anchors.centerIn: parent
                radius: 24
                color: Theme.bg
                border.width: 1
                border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.16)
                clip: true
                focus: true
                Keys.onEscapePressed: root.close()

                Row {
                    anchors.fill: parent
                    spacing: 0

                    Rectangle {
                        id: rail
                        width: 70
                        height: parent.height
                        color: Qt.rgba(Theme.bgPanel.r, Theme.bgPanel.g, Theme.bgPanel.b, 0.55)

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 18
                            spacing: 7

                            Repeater {
                                model: [
                                    { id: "home", icon: "\uf015", label: "Home" },
                                    { id: "media", icon: "\uf001", label: "Media" },
                                    { id: "sound", icon: "\uf028", label: "Sound" },
                                    { id: "display", icon: "\uf108", label: "Display" },
                                    { id: "system", icon: "\uf21e", label: "System" },
                                    { id: "network", icon: "\uf1eb", label: "Wi-Fi" },
                                    { id: "bluetooth", icon: "\uf293", label: "Bluetooth" },
                                    { id: "weather", icon: "\uf6c4", label: "Weather" },
                                    { id: "calendar", icon: "\uf073", label: "Calendar" },
                                    { id: "notifications", icon: "\uf0f3", label: "Notifications" }
                                ]
                                delegate: NavButton {
                                    required property var modelData
                                    glyph: modelData.icon
                                    hint: modelData.label
                                    selected: root.page === modelData.id
                                    onTriggered: root.openPage(modelData.id)
                                }
                            }
                        }
                    }

                    Column {
                        id: content
                        width: parent.width - rail.width
                        height: parent.height
                        spacing: 0

                        RowLayout {
                            id: header
                            width: parent.width
                            height: 62
                            spacing: 9

                            Text {
                                Layout.fillWidth: true
                                Layout.leftMargin: 18
                                text: root.page.charAt(0).toUpperCase() + root.page.slice(1)
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 19
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            HeaderButton { glyph: "\uf013"; hint: "Settings"; onTriggered: root.openSettings() }
                            HeaderButton { glyph: "\uf011"; hint: "Power"; onTriggered: root.openPowerMenu() }
                            HeaderButton {
                                Layout.rightMargin: 16
                                glyph: "\uf00d"
                                hint: "Close"
                                onTriggered: root.close()
                            }
                        }

                        Item {
                            id: pageHost
                            width: parent.width
                            height: parent.height - header.height

                            Column {
                                anchors.fill: parent
                                anchors.leftMargin: 18
                                anchors.rightMargin: 18
                                anchors.bottomMargin: 18
                                spacing: 12
                                visible: root.page === "home"

                                GlassCard {
                                    id: identityCard
                                    width: parent.width
                                    height: 176
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: root.displayUser
                                            color: Theme.text
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 20
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: root.displayUser + "@" + root.hostName
                                            color: Theme.textDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: root.uptimeText
                                            color: Theme.textDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: "MyRice • Quickshell"
                                            color: Theme.textDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                        }
                                    }
                                }

                                Row {
                                    width: parent.width
                                    height: parent.height - identityCard.height - parent.spacing
                                    spacing: 12

                                    Column {
                                        width: Math.round((parent.width - parent.spacing) * 0.58)
                                        height: parent.height
                                        spacing: 10

                                        GlassCard {
                                            width: parent.width
                                            height: Math.round((parent.height - parent.spacing) * 0.58)
                                            Row {
                                                anchors.fill: parent
                                                anchors.margins: 22
                                                spacing: 18
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: "\uf001"
                                                    font.family: Theme.iconFont
                                                    font.pixelSize: 48
                                                    color: Theme.text
                                                }
                                                Column {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width - 72
                                                    spacing: 5
                                                    Text {
                                                        width: parent.width
                                                        text: root.currentTitle
                                                        color: Theme.text
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 15
                                                        font.weight: Font.DemiBold
                                                        elide: Text.ElideRight
                                                    }
                                                    Text {
                                                        width: parent.width
                                                        text: root.currentArtist
                                                        color: Theme.textDim
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 12
                                                        elide: Text.ElideRight
                                                    }
                                                    Row {
                                                        spacing: 8
                                                        HeaderButton {
                                                            glyph: root.player && root.player.isPlaying ? "\uf04c" : "\uf04b"
                                                            hint: "Play / pause"
                                                            available: !!root.player
                                                            onTriggered: root.mediaAction("toggle")
                                                        }
                                                        HeaderButton {
                                                            glyph: "\uf0da"
                                                            hint: "Media controls"
                                                            onTriggered: root.openPage("media")
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        GlassCard {
                                            width: parent.width
                                            height: parent.height - parent.children[0].height - parent.spacing
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 16
                                                Text {
                                                    text: Qt.formatTime(clock.date, "hh:mm")
                                                    color: Theme.text
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 34
                                                    font.weight: Font.DemiBold
                                                }
                                                Column {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 5
                                                    Text {
                                                        text: Qt.formatDate(clock.date, "ddd, dd MMM")
                                                        color: Theme.text
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 13
                                                    }
                                                    Text {
                                                        text: "Weather and forecast"
                                                        color: Theme.textDim
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 11
                                                    }
                                                }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: root.openPage("weather")
                                            }
                                        }
                                    }

                                    GridLayout {
                                        width: parent.width - Math.round((parent.width - parent.spacing) * 0.58) - parent.spacing
                                        height: parent.height
                                        columns: 2
                                        rows: 3
                                        columnSpacing: 10
                                        rowSpacing: 10

                                        ActionTile {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            glyph: "\uf1eb"; label: "Wi-Fi"
                                            active: root.wifiOn
                                            subLabel: root.wifiOn ? (root.networkName || "Connected") : "Off"
                                            onTriggered: root.toggleWifi()
                                            onDetails: root.openPage("network")
                                        }
                                        ActionTile {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            glyph: "\uf293"; label: "Bluetooth"
                                            active: root.btOn; subLabel: root.btOn ? "On" : "Off"
                                            onTriggered: root.toggleBluetooth()
                                            onDetails: root.openPage("bluetooth")
                                        }
                                        ActionTile {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            glyph: "\uf0f4"; label: "Caffeine"
                                            active: root.caffeineOn; subLabel: root.caffeineOn ? "On" : "Off"
                                            onTriggered: root.toggleCaffeine()
                                            onDetails: root.openPage("system")
                                        }
                                        ActionTile {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            glyph: "\uf186"; label: "Night Light"
                                            active: root.nightOn; subLabel: root.nightOn ? "On" : "Off"
                                            onTriggered: root.toggleNight()
                                            onDetails: root.openPage("display")
                                        }
                                        ActionTile {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            glyph: "\uf0f3"; label: "DND"
                                            active: root.dndOn; subLabel: root.dndOn ? "On" : "Off"
                                            onTriggered: root.dndOn = !root.dndOn
                                            onDetails: root.openPage("notifications")
                                        }
                                        ActionTile {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            glyph: "\uf24e"; label: "Balanced"
                                            active: root.powerProfile === "balanced"
                                            subLabel: root.powerProfile
                                            onTriggered: root.setProfile("balanced")
                                            onDetails: root.openPage("system")
                                        }
                                    }
                                }
                            }

                            Column {
                                anchors.fill: parent
                                anchors.margins: 24
                                spacing: 18
                                visible: root.page !== "home"

                                Text {
                                    text: root.page.charAt(0).toUpperCase() + root.page.slice(1)
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 23
                                    font.weight: Font.DemiBold
                                }

                                GlassCard {
                                    visible: root.page === "network"
                                    width: parent.width
                                    height: 150
                                    Column {
                                        anchors.fill: parent; anchors.margins: 20; spacing: 12
                                        Text { text: "Wi-Fi"; color: Theme.text; font.pixelSize: 16; font.family: Theme.fontFamily }
                                        Text { text: root.wifiOn ? (root.networkName || "Wireless enabled") : "Wireless is off"; color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily }
                                        Row {
                                            spacing: 10
                                            HeaderButton { glyph: "\uf1eb"; hint: "Toggle Wi-Fi"; onTriggered: root.toggleWifi() }
                                            HeaderButton { glyph: "\uf013"; hint: "Network connections"; onTriggered: Quickshell.execDetached(["nm-connection-editor"]) }
                                        }
                                    }
                                }

                                GlassCard {
                                    visible: root.page === "bluetooth"
                                    width: parent.width; height: 150
                                    Column {
                                        anchors.fill: parent; anchors.margins: 20; spacing: 12
                                        Text { text: root.btAvailable ? (root.adapter.name || "Bluetooth adapter") : "Bluetooth adapter unavailable"; color: Theme.text; font.pixelSize: 16; font.family: Theme.fontFamily }
                                        Text { text: root.btOn ? "Bluetooth is on" : "Bluetooth is off"; color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily }
                                        HeaderButton { glyph: "\uf293"; hint: "Toggle Bluetooth"; available: root.btAvailable; onTriggered: root.toggleBluetooth() }
                                    }
                                }

                                GlassCard {
                                    visible: root.page === "sound"
                                    width: parent.width; height: 170
                                    Column {
                                        anchors.fill: parent; anchors.margins: 20; spacing: 16
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Output volume"; color: Theme.text; font.pixelSize: 16; font.family: Theme.fontFamily; Layout.fillWidth: true }
                                            Text { text: root.audioReady ? (root.muted ? "Muted" : root.volume + "%") : "No output"; color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily }
                                        }
                                        ValueControl { width: parent.width; value: root.volume; available: root.audioReady; onMoved: value => root.setVolume(value) }
                                        HeaderButton { glyph: root.muted ? "\uf026" : "\uf028"; hint: "Mute"; available: root.audioReady; onTriggered: root.toggleMute() }
                                    }
                                }

                                GlassCard {
                                    visible: root.page === "display"
                                    width: parent.width; height: 196
                                    Column {
                                        anchors.fill: parent; anchors.margins: 20; spacing: 14
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Brightness"; color: Theme.text; font.pixelSize: 16; font.family: Theme.fontFamily; Layout.fillWidth: true }
                                            Text { text: root.brightness + "%"; color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily }
                                        }
                                        ValueControl { width: parent.width; value: root.brightness; onMoved: value => root.setBrightness(value) }
                                        Row {
                                            spacing: 10
                                            HeaderButton { glyph: "\uf186"; hint: "Toggle Night Light"; onTriggered: root.toggleNight() }
                                            Text { text: root.nightOn ? "Night Light on" : "Night Light off"; color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily; anchors.verticalCenter: parent.verticalCenter }
                                        }
                                    }
                                }

                                GlassCard {
                                    visible: root.page === "system"
                                    width: parent.width; height: 205
                                    Column {
                                        anchors.fill: parent; anchors.margins: 20; spacing: 12
                                        Text { text: "Power profile"; color: Theme.text; font.pixelSize: 16; font.family: Theme.fontFamily }
                                        Row {
                                            spacing: 10
                                            Repeater {
                                                model: ["power-saver", "balanced", "performance"]
                                                delegate: HeaderButton {
                                                    required property string modelData
                                                    glyph: modelData === "power-saver" ? "\uf06c" : modelData === "performance" ? "\uf0e7" : "\uf24e"
                                                    hint: modelData
                                                    selected: root.powerProfile === modelData
                                                    onTriggered: root.setProfile(modelData)
                                                }
                                            }
                                        }
                                        Text { text: "Caffeine keeps the session awake while enabled."; color: Theme.textDim; font.pixelSize: 11; font.family: Theme.fontFamily; wrapMode: Text.WordWrap }
                                        HeaderButton { glyph: "\uf0f4"; hint: "Toggle Caffeine"; selected: root.caffeineOn; onTriggered: root.toggleCaffeine() }
                                    }
                                }

                                GlassCard {
                                    visible: root.page === "media"
                                    width: parent.width; height: 190
                                    Column {
                                        anchors.fill: parent; anchors.margins: 20; spacing: 12
                                        Text { text: root.currentTitle; color: Theme.text; font.pixelSize: 16; font.family: Theme.fontFamily }
                                        Text { text: root.currentArtist; color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily }
                                        Row {
                                            spacing: 12
                                            HeaderButton { glyph: "\uf04a"; hint: "Previous"; available: !!root.player && root.player.canGoPrevious; onTriggered: root.mediaAction("previous") }
                                            HeaderButton { glyph: root.player && root.player.isPlaying ? "\uf04c" : "\uf04b"; hint: "Play / pause"; available: !!root.player; onTriggered: root.mediaAction("toggle") }
                                            HeaderButton { glyph: "\uf04e"; hint: "Next"; available: !!root.player && root.player.canGoNext; onTriggered: root.mediaAction("next") }
                                        }
                                    }
                                }

                                GlassCard {
                                    visible: root.page === "calendar" || root.page === "weather" || root.page === "notifications"
                                    width: parent.width; height: 170
                                    Column {
                                        anchors.centerIn: parent; spacing: 8
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: root.page === "calendar" ? Qt.formatDate(clock.date, "MMMM yyyy")
                                                : root.page === "weather" ? "Weather forecast" : "Notification center"
                                            color: Theme.text; font.pixelSize: 18; font.family: Theme.fontFamily
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: root.page === "calendar" ? "Calendar view"
                                                : root.page === "weather" ? "Forecast provider will be connected here"
                                                : "Notification history and Do Not Disturb"
                                            color: Theme.textDim; font.pixelSize: 12; font.family: Theme.fontFamily
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component GlassCard: Rectangle {
        radius: 20
        color: Qt.rgba(Theme.bgCard.r, Theme.bgCard.g, Theme.bgCard.b, 0.78)
        border.width: 1
        border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
        antialiasing: true
    }

    component NavButton: Rectangle {
        id: nav
        property string glyph: ""
        property string hint: ""
        property bool selected: false
        signal triggered()
        width: 48; height: 48; radius: 16
        color: selected ? Qt.rgba(0.86, 0.87, 0.89, 0.96) : "transparent"
        Text {
            anchors.centerIn: parent
            text: nav.glyph
            font.family: Theme.iconFont
            font.pixelSize: 20
            color: nav.selected ? "#151515" : Theme.text
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.triggered()
        }
    }

    component HeaderButton: Rectangle {
        id: btn
        property string glyph: ""
        property string hint: ""
        property bool selected: false
        property bool available: true
        signal triggered()
        width: 42; height: 42; radius: 15
        opacity: available ? 1 : 0.38
        color: selected ? Qt.rgba(0.86, 0.87, 0.89, 0.96) : Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.06)
        border.width: 1
        border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, selected ? 0.24 : 0.10)
        Text {
            anchors.centerIn: parent
            text: btn.glyph
            font.family: Theme.iconFont
            font.pixelSize: 17
            color: btn.selected ? "#151515" : Theme.text
        }
        MouseArea {
            anchors.fill: parent
            enabled: btn.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.triggered()
        }
    }

    component ActionTile: Rectangle {
        id: tile
        property string glyph: ""
        property string label: ""
        property string subLabel: ""
        property bool active: false
        signal triggered()
        signal details()
        radius: 19
        color: active ? Qt.rgba(0.86, 0.87, 0.89, 0.96) : Qt.rgba(Theme.bgCard.r, Theme.bgCard.g, Theme.bgCard.b, 0.72)
        border.width: 1
        border.color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.11)
        Column {
            anchors.centerIn: parent
            spacing: 7
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.glyph
                font.family: Theme.iconFont
                font.pixelSize: 23
                color: tile.active ? "#151515" : Theme.text
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.label
                color: tile.active ? "#151515" : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.subLabel
                color: tile.active ? "#353535" : Theme.textDim
                font.family: Theme.fontFamily
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.triggered()
            onPressAndHold: tile.details()
        }
    }

    component ValueControl: Item {
        id: control
        property real value: 0
        property bool available: true
        signal moved(real value)
        height: 38
        opacity: available ? 1 : 0.4
        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.16)
            Rectangle {
                width: track.width * Math.max(0, Math.min(100, control.value)) / 100
                height: parent.height
                radius: parent.radius
                color: Theme.text
            }
            Rectangle {
                width: 14; height: 14; radius: 7
                x: Math.max(0, Math.min(track.width - width, track.width * control.value / 100 - width / 2))
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.text
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: control.available
            cursorShape: Qt.PointingHandCursor
            function setFromX(x) {
                if (track.width <= 0) return;
                control.moved(Math.max(0, Math.min(100, x / track.width * 100)));
            }
            onPressed: mouse => setFromX(mouse.x)
            onPositionChanged: mouse => { if (pressed) setFromX(mouse.x); }
        }
    }
}
