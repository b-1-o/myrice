# MyRice

A lean Quickshell desktop configuration for CachyOS + Hyprland, with a custom glass Control Center and a matching greetd login screen.

## Goals

- Preserve the user's currently working top bar without redesigning it.
- Rebuild the Control Center around the supplied reference: centered glass window, icon-only left rail, Home overview, media card, quick actions, clock/weather and dedicated pages.
- Use the same neutral, moderately frosted glass material as the top bar, with real Hyprland blur.
- Preserve the current working Wi-Fi, Bluetooth, PipeWire, brightness, Night Light, notification, DND, calendar and weather behaviour.
- Build a small independent greetd greeter with the same visual language.
- Trim unused modules only after measuring actual runtime memory and checking all keybindings/dependencies.
- Keep installation reversible and preserve TTY recovery.

## Layout

```
config/quickshell/
  modules/
    bar/                 # current top bar; preserve as visual baseline
    sidepanel/           # existing controller and providers, to be refactored
    controlcenter/       # new Control Center visual layer
  components/
  services/
greeter/                 # adapted greetd client
install/                 # clean CachyOS installer
docs/
```

## Milestones

1. Import a sanitized source baseline from the currently working Quickshell configuration.
2. Integrate the Control Center visual prototype with existing services and IPC.
3. Verify every destination and action, then test on the current CachyOS installation.
4. Audit modules, timers, subprocesses and memory usage; remove only confirmed-unused features.
5. Adapt and test the greetd greeter separately.
6. Build a clean CachyOS installer with backup/rollback and a TTY fallback.

## Safety

Do not commit user state, notification history, credentials, local wallpapers, machine-specific device state or font binaries. Do not change the current login manager or enable greetd until authentication, session launch and TTY recovery are tested separately.
