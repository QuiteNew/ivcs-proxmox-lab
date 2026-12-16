#!/usr/bin/env bash
# Downloads the newest Debian 13 container template and creates an unprivileged LXC container.
# Usage: bash create-container.sh [ctid]
# Sources: https://pve.proxmox.com/pve-docs/chapter-pct.html
#          https://pve.proxmox.com/pve-docs/pct.1.html and pveam.1.html
set -euo pipefail

id=${1:-200}

if pct status "$id" >/dev/null 2>&1; then
  echo "Container $id already exists." >&2
  exit 1
fi

# Find the newest Debian 13 template for this host's CPU (amd64, not arm64)
# and download it if we don't have it yet.
arch=$(dpkg --print-architecture)
pveam update
template=$(pveam available --section system | awk '{print $2}' | grep "^debian-13-standard_.*_${arch}\.tar" | sort -V | tail -n 1)
if [ -z "$template" ]; then
  echo "No Debian 13 template for $arch found in 'pveam available'." >&2
  exit 1
fi
if ! pveam list local | grep -q "$template"; then
  pveam download local "$template"
fi

while true; do
  read -rsp "Root password for the container (at least 5 characters): " password
  echo
  read -rsp "Type it again: " password2
  echo
  if [ "${#password}" -lt 5 ]; then
    echo "Too short, try again."
  elif [ "$password" != "$password2" ]; then
    echo "The passwords do not match, try again."
  else
    break
  fi
done

pct create "$id" "local:vztmpl/$template" \
  --hostname demo-ct \
  --ostype debian \
  --unprivileged 1 \
  --features nesting=1 \
  --cores 1 \
  --memory 512 \
  --swap 512 \
  --rootfs local-lvm:4 \
  --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --password "$password" \
  --start 1

pct list
echo "Container $id is running. Open a shell in it with: pct enter $id"
