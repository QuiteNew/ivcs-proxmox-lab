# Scripts

Shell scripts for each part of the project, run on the Proxmox host as root unless a script says otherwise.

| Folder | Part |
| --- | --- |
| `01-install-network-storage/` | Network bridge and storage setup after installing Proxmox VE |
| `02-vms-snapshots-templates/` | `qm` scripts for VMs, snapshots, clones and templates |
| `03-lxc-containers/` | `pct` scripts for LXC containers |
| `04-monitoring-alerts/` | Email notification setup and alert tests |
| `05-backups-automation/` | Scheduled backups and `pvesh`/`qm` automation |

Scripts that connect to Proxmox from another machine read connection details from `.env` in the repository root (see `.env.example`).
