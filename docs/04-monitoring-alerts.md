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

Any mail provider with SMTP works. With Gmail:

1. Turn on 2-Step Verification for the Google account.
2. Create an app password at https://myaccount.google.com/apppasswords. Gmail does not accept the normal password over SMTP.
3. Use server `smtp.gmail.com`, port `587`, the full Gmail address as user and the 16-character app password.

Use a separate or student mail account if you can, not your main one.

## 4. Set up email alerts

The script reads the SMTP settings from `.env`. That file is in `.gitignore`, so the password never ends up in git.

1. On Windows, copy `.env.example` to `.env` in the repository folder and fill in the `SMTP_...` lines and `ALERT_EMAIL_TO` (the address that gets the alerts).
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

The test email should arrive within a minute. Check the spam folder too. Running the script again keeps the existing target and matcher and sends another test.

In the GUI, Datacenter > Notifications now lists `email-alerts` next to the default `mail-to-root` target. The **Test** button there sends the same test email.

Part 5 shows a real notification: a backup job emails its result.

## Troubleshooting

- **No test email and an authentication error:** the SMTP user or password is wrong. For Gmail, use an app password, not the normal one.
- **Connection errors:** check `SMTP_HOST` and `SMTP_PORT`. Port 587 with STARTTLS works with most providers.
- **The test says OK but no mail arrives:** look in the spam folder. SMTP targets have no retry, so a message that failed is gone; run the script again.
- **Change a setting later:** edit the target in Datacenter > Notifications, or delete it with `pvesh delete /cluster/notifications/endpoints/smtp/email-alerts` and run the script again.
