#!/usr/bin/env bash
set -u

snap1=$(head -n 1 /proc/stat)
read -r label user nice system idle iowait irq softirq steal rest <<< "$snap1"
sleep 1

snap2=$(head -n 1 /proc/stat)
read -r label2 user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 rest2 <<< "$snap2"

idle_all1=$((idle+iowait))
non_idle1=$((user + nice + system + irq + softirq + steal))
total1=$((idle_all1 + non_idle1))

idle_all2=$((idle2+iowait2))
non_idle2=$((user2 + nice2 + system2 + irq2 + softirq2 + steal2))
total2=$((idle_all2 + non_idle2))

delta_total=$((total2-total1))
delta_idle=$((idle_all2-idle_all1))

echo "$delta_idle"
echo "$delta_total"
