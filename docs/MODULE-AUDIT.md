# Runtime module audit

The source baseline is being imported from the user's currently working Quickshell configuration. The import keeps source QML/JS/scripts and reusable UI assets, but never commits personal state, caches, logs, font binaries or local wallpaper directories.

## Keep by default until references are audited

| Area | Reason |
|---|---|
| bar | User's already configured top bar; visual baseline and primary workflow |
| sidepanel | Existing quick-settings backend, notifications, calendar/weather and IPC |
| settings | Current settings UI and bar configuration |
| powermenu | Header Power action and existing keyboard shortcut |
| launcher | Existing launcher shortcut; verify before trimming |
| osd | Volume/media/system feedback; inspect which instances are enabled |
| lock | Current lock shortcut and session workflow |
| services | Shared Bluetooth, notification, metrics and appearance services |
| components | Shared theme, sliders, popup lifecycle and UI elements |

## Candidate for lazy loading or removal after keybind/reference checks

- cursor trail
- visualizer OSD
- lyrics OSD
- recorder OSD
- Todo / notes
- color picker
- wallpaper tooling and reactive wallpaper effects
- unused alternate bar edges

Do not remove a module just because it is not visible in the screenshot. Search all QML references, IPC calls, Hyprland keybinds and settings routes first.

## Current Control Center integration boundary

The first `ControlCenter.qml` is a visual/interaction prototype. The current live `SidePanel.qml` remains the authoritative backend until its Wi-Fi, Bluetooth, Night Light, brightness, DND, notification, calendar/weather and audio behaviours are connected to the new UI and tested. Do not run both IPC owners for the same `sidepanel` target.
