#!/usr/bin/env bash
# Creates a small Linux VM that boots from an ISO on the "local" storage.
# Usage: bash create-vm.sh <iso-file-name> [vmid]
# Source: https://pve.proxmox.com/pve-docs/qm.1.html
set -euo pipefail

iso=${1:?Usage: bash create-vm.sh <iso-file-name> [vmid]}
id=${2:-100}

if ! pvesm list local --content iso | grep -q "local:iso/$iso"; then
  echo "ISO '$iso' not found on storage 'local'. Upload it first (local > ISO Images)." >&2
  exit 1
fi
if qm status "$id" >/dev/null 2>&1; then
  echo "VM $id already exists." >&2
  exit 1
fi

qm create "$id" \
  --name demo-vm \
  --ostype l26 \
  --cpu x86-64-v2-AES \
  --cores 1 \
  --memory 1024 \
  --scsihw virtio-scsi-single \
  --scsi0 local-lvm:8,iothread=1,discard=on \
  --ide2 "local:iso/$iso,media=cdrom" \
  --net0 virtio,bridge=vmbr0 \
  --boot 'order=scsi0;ide2'

qm config "$id"
echo "Created VM $id. Start it with: qm start $id"
