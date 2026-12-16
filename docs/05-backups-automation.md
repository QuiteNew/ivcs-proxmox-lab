# Part 5: Scheduled backups and automation

Goal: back up the container from part 3 on a schedule to the `backup` storage from part 1, get the result by email (part 4), restore it, and read the host's status with `pvesh`, `qm` and `pct`, and from Windows through the API with a token.

Based on the official docs:
[Backup and Restore](https://pve.proxmox.com/pve-docs/chapter-vzdump.html),
[vzdump man page](https://pve.proxmox.com/pve-docs/vzdump.1.html),
[pvesh man page](https://pve.proxmox.com/pve-docs/pvesh.1.html),
[User Management, API tokens](https://pve.proxmox.com/pve-docs/chapter-pveum.html).

Commands run in the SSH window (`root@pve:~#`) unless the step says Windows. The scripts are in [`scripts/05-backups-automation/`](../scripts/05-backups-automation/).

## 1. Backup job

```
bash scripts/05-backups-automation/create-backup-job.sh
```

The script creates a backup job called `ivcs-backup` for container 200, then runs one backup right away with the same settings:

| Setting | Value | Why |
| --- | --- | --- |
| Guest | `200` (demo-ct) | Pass another ID as the first argument to back up something else |
| Schedule | `21:00` | Every day at 21:00. The format is similar to systemd calendar events. Pass another schedule as the second argument |
| Storage | `backup` | The directory storage from part 1 (`/mnt/backup`) |
| Mode | `snapshot` | Backs up the running container without stopping it. Needs storage with snapshots, which `local-lvm` has |
| Compression | `zstd` | The fastest of the compression options |
| Retention | `keep-last=3` | Older backups are deleted, so the storage does not fill up |

Jobs are stored in `/etc/pve/jobs.cfg` and started by the `pvescheduler` service. In the GUI they are under Datacenter > Backup, where **Run now** starts a job outside its schedule. The backup file appears under `backup` > Backups and on disk in `/mnt/backup/dump/` as `vzdump-lxc-200-<date>-<time>.tar.zst`.

Running the script again keeps the job and makes another backup. With `keep-last=3`, the fourth run deletes the oldest backup.

Our test run: container 200 was stopped, so `vzdump` switched to `stop` mode by itself (snapshot mode is only used for running guests). It packed 651 MiB into a 193 MiB `.tar.zst` file in 52 seconds, and the email "vzdump backup status (pve.lab.local): backup successful" arrived in Mailtrap with a table and the full log. Restoring it as container 201 worked and booted the same Debian.

## 2. Backup email

The backup's result is a notification: `info` when it worked, `error` when it failed. The matcher from part 4 sends it to `email-alerts`, so a mail about the backup of container 200 shows up in the Mailtrap sandbox a minute after the backup.

## 3. Restore

A backup only counts once a restore has worked. Restore the backup as a new container 201, so the original stays untouched:

```
pvesm list backup
pct restore 201 backup:backup/vzdump-lxc-200-<date>-<time>.tar.zst --storage local-lvm
pct start 201
pct enter 201
```

Copy the volume name from `pvesm list backup` (Tab completion does not work there). Inside, it is the same Debian as container 200, even with the hostname `demo-ct`. Leave with `exit`, then remove the copy:

```
pct stop 201
pct destroy 201 --purge
```

## 4. Status report with pvesh, qm and pct

```
bash scripts/05-backups-automation/status-report.sh
```

The script prints the Proxmox version, `qm list`, `pct list`, `pvesm status`, the backup jobs (`pvesh get /cluster/backup --output-format yaml`, because the default table is too wide for a terminal) and the backups on the `backup` storage. For CPU, memory and disk use of every guest run `pvesh get /cluster/resources --type vm` in a wide window.

`pvesh` calls the Proxmox REST API directly on the host, as root, without logging in. `pvesh get` reads, `create`, `set` and `delete` change things. The same paths work over HTTPS from other machines with an API token.

## 5. API token and a call from Windows

An API token lets a script use the API without the root password. We make a read-only one: with privilege separation (`--privsep 1`, the default) the token only gets the rights we give it, and the `PVEAuditor` role can view everything but change nothing.

On the Proxmox host:

```
pveum user token add root@pam monitoring --privsep 1
pveum acl modify / --tokens 'root@pam!monitoring' --roles PVEAuditor
```

The first command prints `full-tokenid` (`root@pam!monitoring`) and `value`, the secret. The docs say the secret is "only displayed/returned once", so put it into `.env` on Windows straight away:

```
PVE_HOST=192.168.181.10
PVE_TOKEN_ID=root@pam!monitoring
PVE_TOKEN_SECRET=<value>
```

Then, in PowerShell on Windows in the repository folder, call the API with the token:

```
$e = @{}; Get-Content .env | Where-Object { $_ -match '^PVE_[A-Z_]+=' } | ForEach-Object { $k, $v = $_ -split '=', 2; $e[$k] = $v }
$auth = "Authorization: PVEAPIToken=$($e.PVE_TOKEN_ID)=$($e.PVE_TOKEN_SECRET)"
$json = curl.exe -sk -H $auth "https://$($e.PVE_HOST):8006/api2/json/cluster/resources?type=vm"
($json | ConvertFrom-Json).data | Format-Table vmid, name, type, status
```

Our test printed:

```
vmid name         type status
---- ----         ---- ------
 100 demo-vm      qemu stopped
 101 linked-clone qemu stopped
 102 full-clone   qemu stopped
 200 demo-ct      lxc  stopped
```

It lists the same guests as `qm list` and `pct list`, read over the network. The header has the form the docs give, `PVEAPIToken=USER@REALM!TOKENID=UUID`. `-k` skips the certificate check because the lab uses Proxmox's self-signed certificate; do not do that against a real server.

The token shows up in the GUI under Datacenter > Permissions > API Tokens, where it can also be removed.

## Troubleshooting

- **"storage 'backup' does not exist":** run part 1's `02-add-backup-storage.sh` first.
- **Snapshot mode fails:** the guest has a disk on storage without snapshots. Use `--mode suspend` or `stop` instead.
- **No backup email:** check that part 4's test email works and look at the task log of the backup (Datacenter > Backup, or the Tasks panel at the bottom).
- **The API call returns nothing or `401`:** check `PVE_TOKEN_ID` and `PVE_TOKEN_SECRET` in `.env`, and that the `pveum acl modify` line ran. Without a role a privilege-separated token sees nothing.
