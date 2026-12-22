# Performance plan

## Baseline

The live Quickshell export instantiates several visual surfaces in `shell.qml`: four bar roots, OSDs, settings, power menu, side panel, notifications, launcher, lock host, cursor trail and other optional tools.

A QML component being declared does not prove it consumes significant RAM. Several windows are lazy-loaded. The existing `SystemStats.qml` uses reference-counted subscriptions so polling starts only when a visible consumer subscribes and stops after the last consumer releases it.

## Target default runtime

Keep:
- The existing top bar on all configured monitors.
- The redesigned Control Center.
- Settings, power menu, launcher and lock screen only where the user's current keybindings or workflows depend on them.
- Existing shared audio, Bluetooth, media and notification services that are actually consumed.

Disable or defer optional visualizers, cursor trails, wallpaper tools, recorder UI, TODO tools and unused alternate bar edges only after checking keybinds and QML references.

## Measure before removing

Capture data under the same session and application load:

1. Fresh login with no application windows.
2. Browser + one terminal, Control Center closed.
3. Browser + one terminal, Control Center open.
4. Optional modules enabled one by one.

Commands:

```sh
free -h
ps -eo pid,ppid,comm,rss,%mem --sort=-rss | head -25
systemd-cgtop --user
```

RSS is useful for ranking, but shared Qt libraries are counted in more than one process. For a better estimate of a process's unique memory footprint, inspect PSS in `/proc/<pid>/smaps_rollup`.

Do not attribute the desktop's total 3 GB use to Quickshell until process-level data supports that conclusion.

## Optimization rules

- No permanent polling while the Control Center is closed.
- Keep network scans, notification history work and weather refreshes demand-driven.
- Reuse the existing event-driven Bluetooth, PipeWire, MPRIS and notification APIs.
- Avoid duplicate shell subprocesses for data already supplied by services.
- Avoid permanent visualizers, cursor trails, high-frequency animations and large blurred layers.
- Compare RSS/PSS before and after each change on the same machine.

No memory reduction target is claimed until a measured before/after baseline exists.
