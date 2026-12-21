#!/usr/bin/env bash
set -u
LC_ALL=C

print_header() {
  echo "=========================================="
  echo "Server Stats — $(hostname)"
  echo "=========================================="
}

show_cpu() {
  local snap1 snap2 label1 user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1 rest1
  local label2 user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 rest2
  local idle_all1 non_idle1 total1 idle_all2 non_idle2 total2
  local delta_total delta_idle delta_busy

  snap1=$(awk '/^cpu / {print; exit}' /proc/stat)
  read -r label1 user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1 rest1 <<< "$snap1"
  sleep 1
  snap2=$(awk '/^cpu / {print; exit}' /proc/stat)
  read -r label2 user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 rest2 <<< "$snap2"

  idle_all1=$((idle1 + iowait1))
  non_idle1=$((user1 + nice1 + system1 + irq1 + softirq1 + steal1))
  total1=$((idle_all1 + non_idle1))

  idle_all2=$((idle2 + iowait2))
  non_idle2=$((user2 + nice2 + system2 + irq2 + softirq2 + steal2))
  total2=$((idle_all2 + non_idle2))

  delta_total=$((total2 - total1))
  delta_idle=$((idle_all2 - idle_all1))
  delta_busy=$((delta_total - delta_idle))

  echo "--- CPU ---"
  if (( delta_total > 0 )); then
    awk -v busy="$delta_busy" -v total="$delta_total" 'BEGIN {
      printf "Total CPU usage: %.1f%%\n", (busy * 100.0) / total
    }'
  else
    echo "Total CPU usage: n/a (zero delta)"
  fi
}

show_memory() {
  echo "--- Memory ---"
  free -m | awk '
    /^Mem:/ {
      total = $2
      free_mem = $4
      avail = ($7 != "" ? $7 : $4)
      used = total - avail
      pct = (total > 0) ? (used * 100.0 / total) : 0
      printf "Total: %d MB | Used (based on available): %d MB (%.1f%%) | Free (raw): %d MB | Available: %d MB\n",
             total, used, pct, free_mem, avail
    }
  '
}

show_disk() {
  echo "--- Disk ---"
  df -hP -x tmpfs -x devtmpfs -x overlay -x squashfs 2>/dev/null | awk '
    NR == 1 { next }
    {
      total_mb += 0
      printf "%-20s Size: %-6s Used: %-6s Avail: %-6s Use%%: %s\n", $6, $2, $3, $4, $5
    }
  '
  df -kP -x tmpfs -x devtmpfs -x overlay -x squashfs 2>/dev/null | awk '
    NR == 1 { next }
    { total += $2; used += $3; avail += $4 }
    END {
      if (total > 0) {
        printf "Total (filtered): Used %.1f GB / %.1f GB (%.1f%%) | Free %.1f GB\n",
               used / 1048576, total / 1048576, (used * 100.0) / total, avail / 1048576
      }
    }
  '
}

show_top_cpu() {
  echo "--- Top 5 processes by CPU ---"
  ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6
}

show_top_mem() {
  echo "--- Top 5 processes by Memory ---"
  ps -eo pid,comm,%mem,%cpu --sort=-%mem | head -n 6
}

show_extra() {
  echo "--- Extra info ---"
  if [[ -r /etc/os-release ]]; then
    . /etc/os-release
    echo "OS: ${PRETTY_NAME:-unknown}"
  fi
  echo "Kernel: $(uname -r)"
  echo "Uptime: $(uptime -p 2>/dev/null || uptime)"
  echo "Load average: $(awk '{print $1, $2, $3}' /proc/loadavg)"
  echo "Logged in users:"
  who || true

  echo "Failed login attempts:"
  if [[ -r /var/log/auth.log ]]; then
    grep -i "failed password" /var/log/auth.log | wc -l
  elif [[ -r /var/log/secure ]]; then
    grep -i "failed password" /var/log/secure | wc -l
  elif command -v journalctl >/dev/null 2>&1; then
    journalctl -u ssh -u sshd --since "today" 2>/dev/null | grep -i "failed" | wc -l || true
  else
    echo "n/a (no readable auth log / permission denied)"
  fi
}

main() {
  print_header
  show_cpu
  echo
  show_memory
  echo
  show_disk
  echo
  show_top_cpu
  echo
  show_top_mem
  echo
  show_extra
}

main
