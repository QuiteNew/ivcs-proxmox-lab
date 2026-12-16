#!/usr/bin/env bash
# Turns a VM into a template, then makes a linked clone and a full clone of it.
# Usage: bash template-and-clone.sh [vmid]
# Source: https://pve.proxmox.com/pve-docs/qm.1.html
set -euo pipefail

src=${1:-100}
linked=$((src + 1))
full=$((src + 2))

for id in "$linked" "$full"; do
  if qm status "$id" >/dev/null 2>&1; then
    echo "VM $id already exists." >&2
    exit 1
  fi
done

if qm status "$src" | grep -q running; then
  qm shutdown "$src" --timeout 60 --forceStop 1
fi

qm template "$src"
echo "VM $src is now a template."

qm clone "$src" "$linked" --name linked-clone
qm clone "$src" "$full" --name full-clone --full 1

qm list
