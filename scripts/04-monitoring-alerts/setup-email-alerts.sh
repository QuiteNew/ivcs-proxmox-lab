#!/usr/bin/env bash
# Sends Proxmox notifications (backups, updates, errors) by email through an SMTP server,
# then sends a test email.
# Usage: bash setup-email-alerts.sh [path-to-env-file]   (default /root/.env)
# Source: https://pve.proxmox.com/pve-docs/chapter-notifications.html
set -euo pipefail

envfile=${1:-/root/.env}
target=email-alerts
matcher=email-alerts-matcher

if [ ! -f "$envfile" ]; then
  echo "$envfile not found. Copy your .env to the Proxmox host first (see docs/04-monitoring-alerts.md)." >&2
  exit 1
fi

# Read KEY=value lines without running the file (Windows line endings are removed).
get() { grep -m1 "^$1=" "$envfile" | cut -d= -f2- | tr -d '\r' || true; }

host=$(get SMTP_HOST)
port=$(get SMTP_PORT)
user=$(get SMTP_USER)
password=$(get SMTP_PASSWORD)
mailto=$(get ALERT_EMAIL_TO)
# Sender address. Defaults to the SMTP user, which is an email address with Gmail but not with Mailtrap.
from=$(get SMTP_FROM)
from=${from:-$user}

for value in "$host" "$port" "$user" "$password" "$mailto"; do
  if [ -z "$value" ]; then
    echo "SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD and ALERT_EMAIL_TO must all be set in $envfile." >&2
    exit 1
  fi
done

# Port 465 uses TLS from the start, port 587 upgrades with STARTTLS.
if [ "$port" = 465 ]; then mode=tls; else mode=starttls; fi

settings=(
  --server "$host"
  --port "$port"
  --mode "$mode"
  --username "$user"
  --password "$password"
  --from-address "$from"
  --mailto "$mailto"
  --comment "IVCS lab email alerts"
)

# Create the target, or update it from .env when it already exists.
if pvesh get "/cluster/notifications/endpoints/smtp/$target" >/dev/null 2>&1; then
  pvesh set "/cluster/notifications/endpoints/smtp/$target" "${settings[@]}"
  echo "Updated SMTP target '$target' ($host:$port, $mode)."
else
  pvesh create /cluster/notifications/endpoints/smtp --name "$target" "${settings[@]}"
  echo "Created SMTP target '$target' ($host:$port, $mode)."
fi

# A matcher without rules matches every notification and sends it to our target.
if pvesh get "/cluster/notifications/matchers/$matcher" >/dev/null 2>&1; then
  echo "Matcher '$matcher' already exists, keeping it."
else
  pvesh create /cluster/notifications/matchers \
    --name "$matcher" \
    --target "$target" \
    --comment "Send every notification to $target"
  echo "Created matcher '$matcher'."
fi

pvesh create "/cluster/notifications/targets/$target/test"
echo "Sent a test email to $mailto. Check the inbox (and the spam folder)."
