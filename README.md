# MyRice

A lean, performance-conscious Quickshell setup for CachyOS + Hyprland.

## Direction

MyRice is built from the user's currently working Quickshell configuration. The existing top bar is the visual and behavioural reference and is not being redesigned as part of the first milestone.

The first implementation milestone is a redesigned Control Center: a compact, polished, frosted-glass surface with restrained monochrome styling, subtle burgundy accents, consistent iconography, and responsive controls.

## Principles

- Keep the existing top bar working and visually unchanged while Control Center is redesigned.
- Split the current monolithic side panel into small, independently understandable QML components.
- Load optional UI lazily; avoid keeping hidden surfaces, animations, and polling loops active.
- Share system-state services and poll only while a visible consumer needs the data.
- Measure process RSS and startup cost before removing modules or claiming memory improvements.
- Keep user-specific state, notification history, hardware details, secrets, and local paths out of this public repository.
- Make installation repeatable and reversible, with backups and no changes to the login manager until the new setup is validated.

## Planned structure

```
config/quickshell/
  shell.qml
  components/
  modules/
    bar/             # preserved working top bar
    controlcenter/   # redesigned Control Center
  services/          # shared, demand-driven state and polling
install/
  install.sh
  packages.txt
docs/
  architecture.md
  performance.md
```

The final layout may change as dependencies are audited. Unused modules will be removed only after confirming that nothing in the bar or Control Center depends on them.

## Milestones

1. Import a clean, non-personal baseline from the live Quickshell export.
2. Redesign Control Center without changing the top bar.
3. Test on the current CachyOS installation and verify interactions.
4. Audit runtime modules, timers, subprocesses, and memory usage.
5. Build a minimal, reversible installer for a clean CachyOS installation.

## Current status

Repository bootstrap only. No Quickshell source files or machine-specific state have been committed yet.
