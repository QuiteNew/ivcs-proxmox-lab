#!/usr/bin/env bash
# Prints a short status report of the Proxmox host using pvesh, qm and pct.
# Usage: bash status-report.sh
# Source: https://pve.proxmox.com/pve-docs/pvesh.1.html
set -euo pipefail

node=$(hostname)

echo "== Proxmox version"
pveversion

echo
echo "== Virtual machines (qm list)"
qm list

echo
echo "== Containers (pct list)"
pct list

echo
echo "== All guests with CPU, memory and disk use (pvesh)"
pvesh get /cluster/resources --type vm

echo
echo "== Storage"
pvesm status

echo
echo "== Backup jobs"
pvesh get /cluster/backup

echo
echo "== Last 5 backup tasks"
pvesh get "/nodes/$node/tasks" --typefilter vzdump --limit 5
