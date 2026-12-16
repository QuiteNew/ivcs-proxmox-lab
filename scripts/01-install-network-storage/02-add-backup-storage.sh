#!/usr/bin/env bash
# Adds a directory storage called "backup" that only holds backups (used in part 5).
# Source: https://pve.proxmox.com/wiki/Storage
set -euo pipefail

id=backup
path=/mnt/backup

mkdir -p "$path"

if grep -q "^dir: $id$" /etc/pve/storage.cfg; then
  echo "Storage '$id' already exists."
else
  pvesm add dir "$id" --path "$path" --content backup
  echo "Added storage '$id' at $path."
fi

pvesm status
