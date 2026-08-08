#!/usr/bin/env bash
# Duck‑Rebinder 2.1 – robust, persistent, systemd‑aware TUI mouse remapping
# Author: Carter the Duck 🦆
# ---------------------------------------------------------

set -euo pipefail
shopt -s nullglob

# ---------- Directories & Files ----------
CONFIG_DIR="${HOME}/.config"
CACHE_DIR="${HOME}/.cache"
CONF_FILE="${CONFIG_DIR}/duck-rebinder.conf"
LOG_FILE="${CACHE_DIR}/duck-rebinder.log"
SYSTEMD_DIR="${HOME}/.config/systemd/user"
SERVICE_FILE="${SYSTEMD_DIR}/duck-rebinder.service"

mkdir -p "${CONFIG_DIR}" "${CACHE_DIR}" "${SYSTEMD_DIR}"
: >"${LOG_FILE}"   # truncate log on each run

log() { echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*" | tee -a "${LOG_FILE}"; }
die() { log "ERROR: $*"; dialog --msgbox "Fatal error:\n$*" 10 60 2>/dev/null || echo "Fatal error: $*"; clear; exit 1; }

# ---------- Ensure Base Tools ----------
for cmd in dialog; do
    command -v "$cmd" >/dev/null || die "Required command \"$cmd\" not installed."
done

# ---------- Helper Dialog Wrappers ----------
msg()      { dialog --msgbox "$1" 10 70; }
yesno()    { dialog --yesno "$1" 8 60 && echo "yes" || echo "no"; }
inputbox() { dialog --stdout --inputbox "$1" 8 70 "$2"; }
menu()     { dialog --stdout --menu "$1" 15 70 8 "$@"; }

# ---------- Detect Display Server ----------
detect_server() {
    if [[ "${XDG_SESSION_TYPE:-}" == "wayland" ]] || [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
        echo "wayland"
    else
        echo "x11"
    fi
}
SERVER=$(detect_server)
log "Display server detected: $SERVER"

# ---------- Verify Server-Specific Dependencies ----------
if [[ $SERVER == "x11" ]]; then
    command -v xmodmap >/dev/null || die "xmodmap is required on X11."
    command -v xbindkeys >/dev/null || die "xbindkeys is required on X11 for key combination binding."
    command -v xdotool >/dev/null || die "xdotool is required on X11 for emitting shortcuts."
    command -v xinput >/dev/null || die "xinput is required on X11 for device selection."
else
    command -v ydotool >/dev/null || die "ydotool is required on Wayland."
    command -v libinput >/dev/null || die "libinput is required for Wayland device detection."
fi

# ---------- Load Existing Configuration ----------
declare -A cfg
if [[ -f "$CONF_FILE" ]]; then
    while IFS='=' read -r k v; do
        [[ $k =~ ^# ]] && continue
        [[ -n "$k" ]] && cfg["$k"]="$v"
    done <"$CONF_FILE"
    log "Loaded configuration from $CONF_FILE"
fi

# ---------- Device Selection ----------
choose_device() {
    local lines=()
    if [[ $SERVER == "x11" ]]; then
        mapfile -t lines < <(xinput --list --short | grep -i 'mouse' || true)
    else
        # Wayland fallback via libinput
        mapfile -t lines < <(libinput list-devices 2>/dev/null | awk '/Device:/{ $1=""; print $0 }' | sed -e 's/^[ \t]*//' || true)
    fi

    [[ ${#lines[@]} -eq 0 ]] && die "No pointer/mouse devices found."

    local menu_items=()
    for i in "${!lines[@]}"; do
        local label
        label=$(echo "${lines[$i]}" | sed -E 's/^\s+//')
        menu_items+=("$i" "$label")
    done

    local idx
    idx=$(dialog --stdout --menu "Select your mouse/trackpad:" 15 70 8 "${menu_items[@]}")
    [[ -z $idx ]] && die "Device selection cancelled."
    cfg[device_idx]="$idx"

    echo "${lines[$idx]}"
}

# ---------- Auto-detect Side Buttons (X11 only) ----------
auto_detect_buttons() {
    [[ $SERVER != "x11" ]] && return 1
    command -v xev >/dev/null || return 1

    local tmp evpid
    tmp=$(mktemp /tmp/duck-xev.XXXXXX)
    
    # Isolate xev strictly to button events
    xev -root -event button >"$tmp" 2>&1 &
    evpid=$!

    msg "We will now capture the side-button clicks.\n\nPress OK, then click your LEFT side button, followed by your RIGHT side button."
    sleep 1

    local btn_nums=()
    mapfile -t btn_nums < <(grep -A 2 "ButtonPress" "$tmp" | grep "detail" | tail -2 | awk '{print $NF}' tr -d ',' || true)

    # Safe process cleanup
    if kill -0 "$evpid" 2>/dev/null; then
        kill "$evpid" 2>/dev/null || true
    fi
    rm -f "$tmp"

    if [[ ${#btn_nums[@]} -eq 2 ]]; then
        echo "${btn_nums[0]} ${btn_nums[1]}"
        return 0
    fi
    return 1
}

# ---------- Interactive Rebinding Execution ----------
run_rebinder_flow() {
    local DEVICE_DESC
    DEVICE_DESC=$(choose_device)
    log "Chosen device: $DEVICE_DESC"

    local BTN_COPY BTN_PASTE btns
    if btns=$(auto_detect_buttons); then
        read -r BTN_COPY BTN_PASTE <<<"$btns"
        msg "Auto-detected side buttons:\n• Copy  → button $BTN_COPY\n• Paste → button $BTN_PASTE"
    else
        BTN_COPY="${cfg[btn_copy]:-8}"
        BTN_PASTE="${cfg[btn_paste]:-9}"
        msg "Auto-detect unavailable or failed – using defaults (8 / 9)."
    fi

    # Manual Validation Loop
    validate_btn() { [[ $1 =~ ^[0-9]+$ ]] && (( $1 >= 1 && $1 <= 20 )); }
    while true; do
        BTN_COPY=$(inputbox "Enter button number for Copy (Ctrl+C):" "$BTN_COPY")
        BTN_PASTE=$(inputbox "Enter button number for Paste (Ctrl+V):" "$BTN_PASTE")
        if validate_btn "$BTN_COPY" && validate_btn "$BTN_PASTE" && [[ $BTN_COPY != $BTN_PASTE ]]; then
            break
        else
            msg "Invalid input – numbers must be integers between 1 and 20, and distinct from each other."
        fi
    done

    cfg[btn_copy]="$BTN_COPY"
    cfg[btn_paste]="$BTN_PASTE"

    # Confirm Plan
    local summary
    summary=$(cat <<EOF
Target Configuration:
  • Button $BTN_COPY → Ctrl+C (Copy)
  • Button $BTN_PASTE → Ctrl+V (Paste)

Server Engine : $SERVER
Input Device  : $DEVICE_DESC

Apply this remapping now?
EOF
    )
    [[ $(yesno "$summary") == "yes" ]] || die "User aborted configuration."

    # Persist Configuration
    {
        echo "# Duck-Rebinder configuration – updated on $(date)"
        for k in device_idx btn_copy btn_paste; do
            printf "%s=%s\n" "$k" "${cfg[$k]}"
        done
    } >"$CONF_FILE"
    log "Configuration saved to $CONF_FILE"

    # Apply Configuration Depending on Backend
    local TMP_MAP TMP_BAK
    TMP_MAP=$(mktemp /tmp/duck-map.XXXXXX)
    TMP_BAK=$(mktemp /tmp/duck-bak.XXXXXX)

    if [[ $SERVER == "x11" ]]; then
        cat >"$TMP_MAP" <<EOF
# Duck-Rebinder xbindkeys mapping
"xdotool key ctrl+c"
    b:$BTN_COPY

"xdotool key ctrl+v"
    b:$BTN_PASTE
EOF
        HAD_BACKUP=0
    if [[ -f "$HOME/.xbindkeysrc" ]]; then
        cp "$HOME/.xbindkeysrc" "$TMP_BAK"
        HAD_BACKUP=1
    fi
        cp "$TMP_MAP" "$HOME/.xbindkeysrc"

        if pgrep -x xbindkeys >/dev/null; then
            pkill -HUP xbindkeys
        else
            xbindkeys &
        fi
        
        msg "X11 mapping active via xbindkeys.\n\nPlease test your side buttons now."

        if [[ $(yesno "Keep this mapping? (No = Rollback)") != "yes" ]]; then
            if [[ $HAD_BACKUP -eq 1 ]]; then
                cp "$TMP_BAK" "$HOME/.xbindkeysrc"
            else
                rm -f "$HOME/.xbindkeysrc"
            fi
            pkill -HUP xbindkeys 2>/dev/null || true
            msg "Rolled back to previous X11 hotkey configuration."
        fi
    else
        cat >"$TMP_MAP" <<EOF
# Duck-Rebinder Wayland mapping (ydotool)
button $BTN_COPY press && key ctrl c && button $BTN_COPY release
button $BTN_PASTE press && key ctrl v && button $BTN_PASTE release
EOF
        export YDOTOOL_SOCKET="${XDG_RUNTIME_DIR:-/tmp}/ydotoolsocket"
        mkdir -p "$(dirname "$YDOTOOL_SOCKET")"

        ydotoold --socket-path="${YDOTOOL_SOCKET}" -d &
        local YD_PID=$!
        echo "$YD_PID" >"$TMP_BAK"

        ydotool -s "$TMP_MAP" >/dev/null 2>&1 || true
        msg "Wayland mapping active (ydotoold PID $YD_PID).\n\nPlease test your side buttons now."

        if [[ $(yesno "Keep Wayland daemon running? (No = Stop)") != "yes" ]]; then
            kill "$YD_PID" 2>/dev/null || true
            rm -f "$YDOTOOL_SOCKET" "$TMP_BAK"
            msg "Wayland background daemon terminated and socket cleared."
        fi
    fi

    rm -f "$TMP_MAP"
}

# ---------- Systemd Generator Functions ----------
install_systemd_service() {
    cat >"$SERVICE_FILE" <<EOF
[Unit]
Description=Duck-Rebinder Wayland Input Daemon (ydotool)
Documentation=https://github.com/carter/duck-rebinder
After=graphical-session.target
Wants=graphical-session.target

[Service]
Type=simple
Environment="YDOTOOL_SOCKET=%t/ydotoolsocket"
ExecStartPre=/usr/bin/mkdir -p %t
ExecStart=/usr/bin/ydotoold --socket-path=%t/ydotoolsocket
Restart=on-failure
RestartSec=2s
KillMode=mixed

[Install]
WantedBy=graphical-session.target
EOF

    systemctl --user daemon-reload
    systemctl --user enable duck-rebinder.service
    log "Systemd unit installed to $SERVICE_FILE and enabled."
    msg "Systemd user service installed and enabled.\n\nTo start immediately, run:\n  systemctl --user start duck-rebinder.service"
}

uninstall_systemd_service() {
    systemctl --user stop duck-rebinder.service 2>/dev/null || true
    systemctl --user disable duck-rebinder.service 2>/dev/null || true
    rm -f "$SERVICE_FILE"
    systemctl --user daemon-reload
    log "Systemd unit removed."
    msg "Systemd user service stopped, disabled, and file deleted."
}

# ---------- Main Menu Interface ----------
main_menu() {
    while true; do
        local choice
        choice=$(menu "Duck-Rebinder 2.1 – Main Menu" \
            1 "Run interactive rebinder (Current session)" \
            2 "Install systemd user service (Wayland persistence)" \
            3 "Uninstall systemd user service" \
            4 "Exit") || break

        case $choice in
            1) run_rebinder_flow ;;
            2) install_systemd_service ;;
            3) uninstall_systemd_service ;;
            4) break ;;
        esac
    done
}

main_menu

clear
cat <<EOF
✅ Duck-Rebinder session completed.

Summary of persistence choices:
• Wayland (systemd service route): Daemon starts automatically on graphical login.
• X11 (xbindkeys route): Configured in ~/.xbindkeysrc. Ensure 'xbindkeys &' is run on login.

Logs written to: ${LOG_FILE}
Quack! 🦆 Happy remapping.
EOF
