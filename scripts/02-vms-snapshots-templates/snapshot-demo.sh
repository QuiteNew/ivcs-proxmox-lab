#!/usr/bin/env bash
# Takes a snapshot, waits while you change something in the VM, then rolls back.
# Usage: bash snapshot-demo.sh [vmid]
# Source: https://pve.proxmox.com/pve-docs/qm.1.html
set -euo pipefail

id=${1:-100}
snap=before-change

qm snapshot "$id" "$snap" --description "State before the snapshot demo"
qm listsnapshot "$id"

read -rp "Now change something in VM $id (for example create a file), then press Enter to roll back. "

qm stop "$id"
qm rollback "$id" "$snap" --start 1
echo "VM $id is back at snapshot '$snap' and running again."

qm delsnapshot "$id" "$snap"
echo "Deleted snapshot '$snap' so the VM can be turned into a template next."
