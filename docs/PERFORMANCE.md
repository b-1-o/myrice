# Performance plan

## What the live export shows

The current `shell.qml` instantiates more than the top bar and Control Center. In addition to four edge-bar instances, it creates OSDs, settings, power menu, notifications, launcher, notes, color picker, display guard, lock host, and cursor trail components.

Some features use `LazyLoader` or demand-driven subscriptions, so their presence in `shell.qml` does not by itself prove they consume significant runtime memory.

The shared `SystemStats.qml` service already uses reference-counted subscriptions. Polling starts when a consumer requests a metric and stops after the last consumer releases it. Preserve this approach.

## Measurement before removal

Do not assume total desktop memory use is caused by Quickshell. Measure each process and the system baseline separately.

Capture at:
1. Fresh login, before opening applications.
2. Browser + one terminal.
3. Control Center closed.
4. Control Center open.
5. Optional modules enabled one at a time.

Useful commands:

```sh
free -h
ps -eo pid,ppid,comm,rss,%mem --sort=-rss | head -25
systemd-cgtop --user
```

RSS is useful for an initial comparison, but shared Qt libraries are counted in multiple processes. Use PSS from `/proc/<pid>/smaps_rollup` for a better per-process estimate when available.

## Optimization rules

- Keep only the top bar, Control Center, and required services in the default shell.
- Load optional modules on demand.
- Stop timers and subprocess polling when no visible consumer needs the data.
- Avoid high-frequency visualizers, cursor trails, and repeated shell subprocesses by default.
- Prefer sysfs / `/proc` reads and shared services over duplicate polling.
- Avoid expensive blur, masks, and shader effects inside large scrolling lists.
- Test animations and blur separately; keep a reduced-effects mode for low-power hardware.

No memory improvement is claimed until before/after measurements are recorded on the same machine and session.
