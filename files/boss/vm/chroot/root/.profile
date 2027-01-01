# Only launch the interactive console dashboard on local TTY (skip SSH sessions)
if [ -z "$SSH_CONNECTION" ]; then
    # Suppress kernel console spam (works in both BusyBox dmesg and Debian util-linux)
    dmesg -n 1

    # Sync clock from boss.local (BusyBox ntpd on Alpine, ntpdate on Debian)
    if command -v ntpd >/dev/null 2>&1; then
        ntpd -n -q -p boss.local 2>/dev/null || true
    elif command -v ntpdate >/dev/null 2>&1; then
        ntpdate boss.local 2>/dev/null || true
    fi

    # Launch screen dashboard
    screen -c /root/.config/screen/console

    # If user detaches or exits screen, drop into an interactive bash shell
    exec bash
fi