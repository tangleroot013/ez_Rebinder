Duck-Rebinder 2.1 Administration Guide & Hardening SummaryRequirements & InstallationInstall the necessary desktop input utilities based on your system architecture:# Ubuntu / Debian
sudo apt install dialog xinput xmodmap xbindkeys xdotool ydotool libinput-tools xev

# Fedora
sudo dnf install dialog xinput xmodmap xbindkeys xdotool ydotool libinput-utils xev
Unprivileged /dev/uinput Access Setup (Wayland)If running ydotool on Wayland without root, set up explicit permissions for /dev/uinput:Create a udev rule at /etc/udev/rules.d/80-duck-uinput.rules:KERNEL=="uinput", GROUP="input", MODE="0660"
Add your current user account to the input group:sudo usermod -aG input "$USER"
Log out and back in to apply group membership changes.Quick Recovery & Safe Emergency ResetIf a button remapping locks mouse input or exhibits unexpected repeat behavior, run the appropriate rescue sequence:X11 Emergency Reset# Clear custom xbindkeys configuration and reload daemon
rm -f ~/.xbindkeysrc
pkill -HUP xbindkeys 2>/dev/null || true

# Restore default 10-button pointer layout
xmodmap -e "pointer = 1 2 3 4 5 6 7 8 9 10" 2>/dev/null || true
killall xev xbindkeys xdotool 2>/dev/null || true
echo "X11 input states reset."
Wayland Emergency Reset# Stop background systemd user unit if active
systemctl --user stop duck-rebinder.service 2>/dev/null || true

# Force terminate stuck daemon instances and clear domain socket
killall ydotoold ydotool 2>/dev/null || true
rm -f "${XDG_RUNTIME_DIR:-/tmp}/ydotoolsocket"
echo "Wayland daemon terminated and sockets removed."
Systemd User Service Control SheetTaskCommandEnable & Start Servicesystemctl --user enable --now duck-rebinder.serviceCheck Active Statussystemctl --user status duck-rebinder.serviceView Realtime Logsjournalctl --user -u duck-rebinder.service -fStop Daemonsystemctl --user stop duck-rebinder.service
### What to Do Next

1. Save `duck-rebinder.sh` to your local environment and make it executable:
   ```bash
   chmod +x duck-rebinder.sh
   ./duck-rebinder.sh
