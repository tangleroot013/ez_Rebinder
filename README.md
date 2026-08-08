# ez_Rebinder (duck-rebinder)

A lightweight, privacy-focused TUI for remapping side mouse buttons to
keyboard macros on Linux. Works on both X11 and Wayland.

## Requirements

| Backend | Tools required |
|---------|----------------|
| X11     | `dialog`, `xmodmap`, `xbindkeys`, `xdotool`, `xinput` |
| Wayland | `dialog`, `ydotool`, `libinput` |

## Usage

```bash
chmod +x duck-rebinder.sh
./duck-rebinder.sh
```

The TUI guides you through:

1. Auto-detection of display server (X11 or Wayland)
2. Mouse device selection
3. Button assignment for copy (Ctrl+C) and paste (Ctrl+V)
4. Apply, test live, rollback if needed
5. Optional systemd user service install (Wayland persistence)

## Config

Saved to `~/.config/duck-rebinder.conf` after first run:

```ini
# Duck-Rebinder configuration
device_idx=0
btn_copy=8
btn_paste=9
```

## Systemd (Wayland)

```bash
# Install via the TUI (option 2), then:
systemctl --user start   duck-rebinder.service
systemctl --user status  duck-rebinder.service
journalctl --user -u duck-rebinder.service -f

# Remove via the TUI (option 3)
```

## License

MIT
