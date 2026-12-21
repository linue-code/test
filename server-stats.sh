#!/usr/bin/env bash
set -u

snap1=$(head -n 1 /proc/stat)
echo "$snap1"
