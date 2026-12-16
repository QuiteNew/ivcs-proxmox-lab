#!/usr/bin/env bash
# Creates a scheduled backup job for a guest and runs one backup right away.
# Usage: bash create-backup-job.sh [vmid] [schedule]   (defaults: 200 and "21:00", every day at 21:00)
# Sources: https://pve.proxmox.com/pve-docs/chapter-vzdump.html
#          https://pve.proxmox.com/pve-docs/vzdump.1.html
set -euo pipefail

id=${1:-200}
schedule=${2:-21:00}
job=ivcs-backup
storage=backup

# Snapshot mode backs up a running guest without stopping it (local-lvm supports snapshots).
# zstd compresses fast, and keep-last=3 deletes older backups so the storage does not fill up.
options=(--storage "$storage" --mode snapshot --compress zstd --prune-backups keep-last=3)

if pvesh get "/cluster/backup/$job" >/dev/null 2>&1; then
  echo "Backup job '$job' already exists, keeping it."
else
  pvesh create /cluster/backup \
    --id "$job" \
    --vmid "$id" \
    --schedule "$schedule" \
    --enabled 1 \
    --comment "IVCS lab backup of guest $id" \
    "${options[@]}"
  echo "Created backup job '$job': guest $id, schedule '$schedule', storage '$storage'."
fi

pvesh get /cluster/backup

# Run one backup now with the same settings. Its result is sent as a notification (part 4).
vzdump "$id" "${options[@]}"

echo
echo "Backups on storage '$storage':"
pvesm list "$storage"
