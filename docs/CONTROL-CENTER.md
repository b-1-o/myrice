# Control Center redesign

## Existing implementation

The live export uses `modules/sidepanel/SidePanel.qml` as the Control Center entry point. It is a 2,613-line QML file and currently combines:

- Calendar and weather view (`CalendarWeather.qml`)
- Quick-action tiles: Wi-Fi, Bluetooth, Do Not Disturb, Game Mode, Night Light, and Brightness
- Notification list, grouping, history, and toast handling
- Display brightness and night-light control
- Per-panel state, sizing, anchoring, keyboard navigation, and accessibility behaviour

The existing panel is lazily mounted through a `LazyLoader`. Keep this lifecycle behaviour unless profiling proves a better alternative.

## Redesign direction

The new Control Center should feel like a native, compact, premium surface rather than a settings dashboard:

- Dark translucent glass with actual compositor blur
- Restrained monochrome palette with a subtle burgundy accent
- No cyan/green cast, no excessive gold, no decorative emoji
- Consistent outline iconography and compact typography
- Rounded, quiet surfaces with thin borders and restrained shadows
- Smooth but short transitions; respect reduced-animation / game-mode settings
- Responsive sizing and clean spacing at laptop and external-monitor resolutions

## Suggested composition

1. **Header** — time/date and a compact status summary.
2. **Connectivity** — Wi-Fi and Bluetooth as clear primary controls, with connection state.
3. **Quick controls** — Do Not Disturb, Game Mode, Night Light and other enabled actions.
4. **Sliders** — brightness and volume, with visible current values and device context where available.
5. **Notifications** — grouped, dismissible notifications with a compact empty state.
6. **Calendar/weather** — accessible without forcing the whole panel to become tall.

The first pass should focus on layout, typography, states, and interaction consistency. Do not add extra features until the existing actions are reliable.

## Refactor rules

- Replace the monolithic side panel gradually; do not remove the working panel until the new one passes interaction checks.
- Extract small components (header, toggle tile, slider row, notification card, calendar block).
- Keep system actions in service/helper code, not inside visual delegates.
- Keep keyboard navigation, focus, outside-click dismissal, and monitor-aware anchoring.
- Persist only user-editable preferences; do not commit machine-specific runtime state.
