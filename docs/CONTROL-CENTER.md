# MyRice Control Center

The supplied screenshot is the target composition. It is a guide for hierarchy and placement, while MyRice keeps its own existing monochrome glass material.

## Composition

- A single centered panel, approximately 780 × 720 px at 1920 × 1080, responsive to laptop screens.
- Icon-only vertical rail on the left.
- Header on the right with current page title and Settings, Power, Close.
- Home page:
  - Full-width identity/session card.
  - Large media card on the lower left.
  - Clock/date/weather card below the media card.
  - Six quick actions in a two-column, three-row grid on the lower right: Wi-Fi, Bluetooth, Caffeine, Night Light, DND, power profile.
- The panel remains in the same centered position when navigating; only page content changes.
- Escape and outside click close the panel. Clicks outside must reach the underlying application.
- The wallpaper remains visible. Do not dim the whole desktop.

## Material and visual language

- Use the same neutral smoked-glass material as the working top bar, with actual Hyprland compositor blur.
- Preserve the top bar's current theme palette, font settings and icon fonts.
- Enough opacity for readable controls; no flat opaque rectangle pretending to be glass.
- Monochrome text and icons, subtle borders, restrained shadows and short transitions.
- No cyan/green cast, gold, emoji, stickers, 3D tilt, perspective, excessive shadows or bouncy motion.

## Navigation destinations

| Rail section | Required destination |
|---|---|
| Home | Identity, player, clock/weather, quick actions |
| Media | MPRIS player and only the controls supported by the current player |
| Sound | Default PipeWire sink, output selection, volume and mute |
| Display | Brightness and Night Light |
| System | Power profile, Caffeine and Game Mode |
| Wi-Fi | Current SSID, radio state, available networks and connection controls |
| Bluetooth | Adapter state and paired/connected device controls |
| Weather | Existing forecast page/provider |
| Calendar | Existing calendar page/provider |
| Notifications | Existing notification history, grouping, dismiss and DND |

Header controls:
- Settings opens the existing full settings window.
- Power opens the existing power menu.
- Close dismisses the Control Center.

## Integration strategy

The live Quickshell export already contains a substantial implementation in `modules/sidepanel/SidePanel.qml` and `modules/sidepanel/CalendarWeather.qml`. It already implements:
- Stable section navigation through the `sidepanel` IPC target.
- Wi-Fi state and radio actions.
- Bluetooth adapter state and power actions.
- Brightness with throttled writes.
- Night Light with restore/retry logic.
- Notification history, grouping, DND and notification IPC.
- Calendar/weather content and state.
- Audio through PipeWire.

The redesign must preserve these behaviours. Do not replace them with duplicate shell commands, fake local toggle state, or permanent polling timers. The new visual component should be integrated into the existing sidepanel controller, or the existing controller's behaviour must be migrated and tested before it is removed.

The current `ControlCenter.qml` in this branch is a first visual/interaction prototype. It is not yet integrated with `shell.qml`, and its notification, weather, calendar and full device-management destinations still need to be connected to the original providers. Do not treat it as a finished replacement.

## Performance

- Lazy-load the complete window when opened.
- No polling while closed.
- Reuse existing event-driven Quickshell, PipeWire, Bluetooth and notification services.
- Do not spawn a new daemon for volume, media, network or system metrics.
- Use one shared source for each system state.
- Keep animations short and avoid continuously running effects.
