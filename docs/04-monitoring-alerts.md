# Part 4: Monitoring and email alerts

Goal: read the built-in monitoring graphs, and get Proxmox notifications (backups, updates, errors) by email through an SMTP server.

Based on the official docs:
[Notifications](https://pve.proxmox.com/pve-docs/chapter-notifications.html),
[Host System Administration, External Metric Server](https://pve.proxmox.com/pve-docs/chapter-sysadmin.html).

## 1. Monitoring graphs

Proxmox records CPU, memory, network and disk activity for the host and for every VM and container. No setup is needed.

- **Host:** pve > Summary
- **VM or container:** for example 200 (demo-ct) > Summary

The dropdown in the top right of each Summary page picks the time range (hour, day, week, month, year) and whether each point shows the average or the maximum. Datacenter > Summary shows the whole cluster at once.

The same numbers are available on the command line through the API:

```
pvesh get /cluster/resources --type vm    # every VM and container with CPU, memory and disk use
pvesh get /nodes/pve/status               # the host: CPU, memory, uptime, kernel
```

**Demo: make a graph move.** Start the container from part 3 and keep its CPU busy for two minutes:

```
pct start 200
pct enter 200
timeout 120 yes > /dev/null
exit
```

On 200 > Summary, set the range to Hour (maximum) and watch the CPU graph climb to 100% and drop again when `timeout` ends.

Proxmox also can send these statistics to an external metric server (Graphite, InfluxDB or OpenTelemetry, configured under Datacenter > Metric Server), for example to draw dashboards in Grafana. We do not need that for the lab.

## 2. How notifications work

The docs describe three parts:

| Part | What it is | Ours |
| --- | --- | --- |
| Event | Something happened: a backup finished or failed, updates are available, a node was fenced | Backups (part 5), package updates |
| Matcher | A rule that decides which events go where | `email-alerts-matcher`: every event |
| Target | Where the message goes: sendmail, SMTP, Gotify or a webhook | `email-alerts`: SMTP to our inbox |

Severities are `info`, `notice`, `warning`, `error` and `unknown`. A successful backup is `info`, a failed one is `error`.

Proxmox does not send alerts for thresholds such as "CPU above 90%". Notifications are about events. Threshold alerts would need an external metric server with its own alerting.

The configuration is stored in `/etc/pve/notifications.cfg`. Secrets such as the SMTP password go to `/etc/pve/priv/notifications.cfg`, which only root can read. In the GUI everything is under Datacenter > Notifications.

## 3. SMTP account

Any mail provider with SMTP works. We use **Mailtrap Email Testing** in the lab: a free test service that catches every email in a web inbox instead of delivering it, so no real mailbox or 2-Step Verification is needed.

1. Sign up at https://mailtrap.io.
2. Open Email Testing > Inboxes > My Inbox > **SMTP** (Integration) and note host, port, username and password.
3. In `.env` use those values with port `587` or `2525`. The username is a random code, not an email address, so also set `SMTP_FROM` (for example `proxmox@pve.lab.local`). `ALERT_EMAIL_TO` can be any address, Mailtrap catches all of them.

```
SMTP_HOST=sandbox.smtp.mailtrap.io
SMTP_PORT=2525
SMTP_USER=<username from Mailtrap>
SMTP_PASSWORD=<password from Mailtrap>
ALERT_EMAIL_TO=team@example.com
SMTP_FROM=proxmox@pve.lab.local
```

To get alerts in a real mailbox instead, use Gmail. It needs 2-Step Verification on the Google account, because Gmail only accepts an app password over SMTP:

1. Create an app password at https://myaccount.google.com/apppasswords (it is not available for accounts without 2-Step Verification, and often not for school accounts).
2. Use server `smtp.gmail.com`, port `587`, the full Gmail address as `SMTP_USER` and the 16 letters without spaces as `SMTP_PASSWORD`. `SMTP_FROM` can stay empty.

## 4. Set up email alerts

The script reads the SMTP settings from `.env`. That file is in `.gitignore`, so the password never ends up in git.

1. On Windows, copy `.env.example` to `.env` in the repository folder (`Copy-Item .env.example .env`, then `notepad .env`) and fill in the `SMTP_...` lines and `ALERT_EMAIL_TO` (the address that gets the alerts).
2. Copy the script and the `.env` to the Proxmox host and protect the `.env`:

   ```
   scp -r scripts root@192.168.181.10:/root/
   scp .env root@192.168.181.10:/root/.env
   ssh root@192.168.181.10
   chmod 600 /root/.env
   ```

3. Run the script:

   ```
   bash scripts/04-monitoring-alerts/setup-email-alerts.sh
   ```

It creates the SMTP target `email-alerts` (port 465 uses `tls`, other ports `starttls`), creates the matcher `email-alerts-matcher` with no rules, which matches every notification, and sends a test email with:

```
pvesh create /cluster/notifications/targets/email-alerts/test
```

The test email should arrive within a minute: in the Mailtrap inbox on the website, or with Gmail in the real inbox (check the spam folder too). Running the script again updates the target with the values from `.env`, keeps the matcher and sends another test. So after fixing a typo in `.env`, copy it over again and rerun the script.

In the GUI, Datacenter > Notifications now shows:

| | Built-in | Ours |
| --- | --- | --- |
| Target | `mail-to-root` (sendmail, to root@pam's email address) | `email-alerts` (smtp) |
| Matcher | `default-matcher` (routes all notifications to `mail-to-root`) | `email-alerts-matcher` (every notification to `email-alerts`) |

Both matchers apply, so every event goes to both targets. `mail-to-root` sends with the host's own mail server, which mail providers usually reject or file as spam when it comes from a lab without a proper mail domain. That is why we add the SMTP target. The **Test** button on `email-alerts` sends the same test email as the script.

Our test email arrived in Mailtrap from `Proxmox VE <proxmox@pve.lab.local>` with the subject "Test notification" and the text "This is a test of the notification target 'email-alerts'."

Part 5 shows a real notification: a backup job emails its result.

## Troubleshooting

- **`535 Invalid credentials`:** the SMTP user or password is wrong. Copy them again with the copy buttons (a password copied while hidden as dots does not work), copy `.env` to the host again and rerun the script. For Gmail, use an app password, not the normal one.
- **Connection errors:** check `SMTP_HOST` and `SMTP_PORT`. Port 587 with STARTTLS works with most providers.
- **The test says OK but no mail arrives:** look in the spam folder. SMTP targets have no retry, so a message that failed is gone; run the script again.
- **Change a setting later:** edit the target in Datacenter > Notifications, or delete it with `pvesh delete /cluster/notifications/endpoints/smtp/email-alerts` and run the script again.
