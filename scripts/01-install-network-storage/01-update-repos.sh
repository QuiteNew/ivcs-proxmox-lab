#!/usr/bin/env bash
# Switches Proxmox VE 9 from the enterprise repositories to the free
# no-subscription repository, then updates the host.
# Source: https://pve.proxmox.com/wiki/Package_Repositories
set -euo pipefail

. /etc/os-release
if [ "$VERSION_CODENAME" != "trixie" ]; then
  echo "This script is for Proxmox VE 9 (Debian 13 trixie)." >&2
  exit 1
fi

dir=/etc/apt/sources.list.d

# Disable the enterprise repositories with an "Enabled: no" line.
for f in "$dir/pve-enterprise.sources" "$dir/ceph.sources"; do
  if [ -f "$f" ] && ! grep -q '^Enabled: no' "$f"; then
    sed -i '/^Types:/a Enabled: no' "$f"
    echo "Disabled $f"
  fi
done

# Add the no-subscription repository.
cat > "$dir/proxmox.sources" <<'SRC'
Types: deb
URIs: http://download.proxmox.com/debian/pve
Suites: trixie
Components: pve-no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
SRC
echo "Wrote $dir/proxmox.sources"

apt update
apt -y full-upgrade
