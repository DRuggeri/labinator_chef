#!/bin/sh
PREV="/tmp/vmtop.prev"
CURR="/tmp/vmtop.curr"
NOW=$(awk '{gsub(/\./, "", $1); print $1}' /proc/uptime)
NCPUS=$(nproc)

# Collect cpu.time (ns), balloon.current (KiB), and balloon.usable (KiB)
virsh domstats --cpu-total --balloon 2>/dev/null | awk -F= '
/^Domain:/ {
    if (vm != "") printf "%s|%s|%s|%s\n", vm, cpu+0, cur+0, usable
    gsub(/^Domain: '\''|'\''$/, "", $0)
    vm = $0; cpu = 0; cur = 0; usable = ""
}
/cpu\.time=/ { cpu = $2 }
/balloon\.current=/ { cur = $2 }
/balloon\.usable=/ { usable = $2 }
END {
    if (vm != "") printf "%s|%s|%s|%s\n", vm, cpu+0, cur+0, usable
}' > "$CURR"

PREV_TS=$(head -n 1 "$PREV" 2>/dev/null | grep -E '^[0-9]+$' || echo $((NOW - 200)))
DT_CS=$((NOW - PREV_TS))
[ "$DT_CS" -le 0 ] && DT_CS=200

printf "%-18s %-7s %7s %8s\n" "VM NAME" "STATE" "CPU %" "RAM"
printf "%-18s %-7s %7s %8s\n" "-------" "-----" "-----" "---"

for vm in $(virsh list --all --name); do
    state=$(virsh domstate "$vm" 2>/dev/null)
    line=$(awk -F'|' -v v="$vm" '$1 == v {print $0}' "$CURR")
    cpu_now=$(echo "$line" | cut -d'|' -f2)
    cur_kib=$(echo "$line" | cut -d'|' -f3)
    usable_kib=$(echo "$line" | cut -d'|' -f4)

    prev_line=$(awk -F'|' -v v="$vm" '$1 == v {print $0}' "$PREV" 2>/dev/null)
    cpu_prev=$(echo "$prev_line" | cut -d'|' -f2)

    if [ -n "$cpu_prev" ] && [ -n "$cpu_now" ] && [ "$cpu_now" -ge "$cpu_prev" ]; then
        cpu_pct=$(awk -v d="$((cpu_now - cpu_prev))" -v dt="$DT_CS" -v n="$NCPUS" \
            'BEGIN { printf "%.1f%%", (d / (dt * 10000000 * n)) * 100 }')
    else
        cpu_pct="0.0%"
    fi

    # Calculate actual used RAM: prefer guest balloon (cur - usable), else QEMU host VmRSS
    if [ "$state" != "running" ]; then
        used_kib=0
    elif [ -n "$usable_kib" ] && [ "$cur_kib" -ge "$usable_kib" ]; then
        used_kib=$((cur_kib - usable_kib))
    else
        pid=$(cat "/var/run/libvirt/qemu/${vm}.pid" 2>/dev/null)
        used_kib=$(awk '/^VmRSS:/ {print $2}' "/proc/${pid}/status" 2>/dev/null)
    fi

    # Format RAM compactly (e.g., 512M or 1.4G)
    ram_str=$(awk -v k="${used_kib:-0}" 'BEGIN {
        if (k >= 1048576) printf "%.1fG", k / 1048576;
        else printf "%dM", k / 1024;
    }')

    # Truncate VM name to 18 chars so narrow panes never wrap
    short_vm=$(printf "%.18s" "$vm")
    printf "%-18s %-7s %7s %8s\n" "$short_vm" "$state" "$cpu_pct" "$ram_str"
done

{ echo "$NOW"; cat "$CURR"; } > "$PREV"