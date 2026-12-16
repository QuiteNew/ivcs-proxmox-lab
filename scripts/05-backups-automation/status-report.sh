#!/usr/bin/env bash
# Prints a short status report of the Proxmox host using pvesh, qm and pct.
# Usage: bash status-report.sh
# Source: https://pve.proxmox.com/pve-docs/pvesh.1.html
set -euo pipefail

echo "== Proxmox version"
pveversion

echo
echo "== Virtual machines (qm list)"
qm list

echo
echo "== Containers (pct list)"
pct list

echo
echo "== Storage"
pvesm status

# The pvesh table is too wide for a normal terminal, so this uses the list (yaml) format.
echo
echo "== Backup jobs (pvesh)"
pvesh get /cluster/backup --output-format yaml

echo
echo "== Backups on storage 'backup' (the date is in the file name)"
pvesm list backup
