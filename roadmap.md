# ez_Rebinder Roadmap

**Current state (v2.2.0-beta):** Working `dialog`-based TUI for X11 and
Wayland. Two mouse buttons mappable to copy/paste. Flat `key=value` config.
Optional systemd user service for Wayland persistence. Rollback on X11.

---

## v2.3 — Hardening & DX

- [ ] BATS smoke suite: syntax, dep detection, config parser, service file
- [ ] `--check` flag: verify deps + display server, print result, exit 0/1
- [ ] `--dry-run` flag: print planned xbindkeys/ydotool config, no changes
- [ ] Expand mappable buttons beyond copy/paste (configurable macro list)
- [ ] YAML config migration (`~/.config/ez_rebinder/config.yaml` via `yq`)
- [ ] Panic chord: simultaneous BTN_SIDE + BTN_EXTRA kills Wayland daemon
- [ ] GitHub Actions CI: shellcheck + bats on push/PR

## v3.0 — Platform Expansion

- [ ] macOS: Quartz event tap integration
- [ ] Windows: low-level hook API service
- [ ] Shared YAML schema valid across all platforms
- [ ] Community profile registry (ez-Rebinder-Profiles org repo)

## v4.0 — Intelligence

- [ ] Active window detection → auto-switch profiles
- [ ] Tap vs hold duration → different macros per button
- [ ] Local web UI (localhost) for visual config editing

---

## Completed

- [x] X11 wizard: `xbindkeys` + `xdotool` + `xmodmap`
- [x] Wayland wizard: `ydotool` + `libinput`
- [x] Systemd user service for Wayland persistence
- [x] `.xbindkeysrc` rollback (HAD_BACKUP flag)
- [x] Display server auto-detection before dep checks
- [x] Flat `key=value` config persistence
- [x] `.gitignore`, conventional commits, CI-ready repo structure
