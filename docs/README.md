# Project documentation

This is the overview of our IVCS lab: how it is built, what runs where, and in which order to read the guides. Each part has its own guide with the steps, the scripts and our test results.

The full submitted documentation, with the requirements, the design analysis, a usage tutorial with screenshots and the LLM tools reflection, is [IVCS-Proxmox-Lab-Documentation.docx](IVCS-Proxmox-Lab-Documentation.docx). The slides are in [presentation/IVCS-Proxmox-Lab.pptx](../presentation/IVCS-Proxmox-Lab.pptx).

| Part | Guide | Shows |
| --- | --- | --- |
| 1 | [Install, network and storage](01-install-network-storage.md) | Nested virtualization, installing Proxmox VE, the `vmbr0` bridge, repositories, a backup storage |
| 2 | [VMs, snapshots, clones and templates](02-vms-snapshots-templates.md) | A KVM VM with `qm`, snapshot and rollback, a template with a linked and a full clone |
| 3 | [LXC containers](03-lxc-containers.md) | Container templates with `pveam`, an unprivileged container with `pct`, VM versus container |
| 4 | [Monitoring and email alerts](04-monitoring-alerts.md) | The built-in graphs, notification targets and matchers, alerts over SMTP |
| 5 | [Backups and automation](05-backups-automation.md) | A scheduled backup job with an email, a restore, a status report, an API token |

Read them in order: every part builds on the one before.

## Architecture

Proxmox VE runs as one virtual machine inside VMware Workstation on a Windows laptop. Our own VMs and containers then run inside Proxmox, so the KVM VMs are nested one level deeper.

```mermaid
flowchart TB
    subgraph pc["Windows 11 laptop"]
        browser["Browser: web UI on port 8006"]
        ps["PowerShell: SSH, scp, API calls"]
        subgraph vmware["VMware Workstation, NAT network VMnet8 (192.168.181.0/24)"]
            subgraph pve["Proxmox VE 9.3.1 VM: pve.lab.local, 192.168.181.10"]
                bridge["Bridge vmbr0"]
                vm["KVM VMs 100-102 (Alpine)"]
                ct["LXC container 200 (Debian)"]
                storage["Storage: local, local-lvm, backup"]
            end
        end
    end
    mailtrap["Mailtrap sandbox (SMTP)"]
    browser --> pve
    ps --> pve
    vm --- bridge
    ct --- bridge
    pve -- "alerts and backup results" --> mailtrap
```

Two things make the nesting work:

- **Hardware virtualization is passed through.** VMware's "Virtualize Intel VT-x/EPT or AMD-V/RVI" gives the Proxmox VM the CPU features KVM needs. On Windows this only works when Hyper-V and Memory integrity are off (part 1).
- **One network for everything.** The Proxmox VM sits on VMware's NAT network. `vmbr0` connects our VMs and containers to that same network, so they get addresses from VMware's DHCP and reach the internet through VMware.

## Lab inventory

The values from our test lab. Another PC gets a different NAT subnet, so adjust the addresses.

**Host**

| Item | Value |
| --- | --- |
| Laptop | Windows 11 Pro, Intel Core i7-13700H, 40 GB RAM |
| Hypervisor | VMware Workstation Pro 26H1 |
| Network | VMnet8 (NAT), subnet `192.168.181.0/24`, gateway and DNS `192.168.181.2`, Windows side `192.168.181.1` |

**Proxmox VM**

| Item | Value |
| --- | --- |
| Hardware | 2 vCPUs with VT-x passed through, 8 GB RAM, 65 GB SCSI disk, 1 NIC on NAT |
| System | Proxmox VE 9.3.1 on Debian 13, kernel `7.0.14-34-pve` |
| Name and address | `pve.lab.local`, `192.168.181.10/24` on `vmbr0` (card `nic0`) |
| Web UI | `https://192.168.181.10:8006`, user `root`, realm Linux PAM |
| Repositories | Enterprise disabled, `pve-no-subscription` enabled |

**Guests**

| ID | Name | Type | Details |
| --- | --- | --- | --- |
| 100 | `demo-vm` | KVM template | Alpine 3.25.1, 1 core, 1 GB RAM, 8 GB disk on `local-lvm` |
| 101 | `linked-clone` | KVM VM | Linked clone of 100 |
| 102 | `full-clone` | KVM VM | Full clone of 100 |
| 200 | `demo-ct` | LXC container | Debian 13.6, unprivileged, 1 core, 512 MB RAM, 4 GB disk, DHCP |

VMs and containers share one ID range. We keep VMs at 100 and up and containers at 200 and up.

**Storage**

| Storage | Type | Where | Holds |
| --- | --- | --- | --- |
| `local` | Directory | `/var/lib/vz` | ISO images, container templates |
| `local-lvm` | LVM-thin, about 20.6 GiB | Volume group `pve`, pool `data` | VM and container disks, snapshots, linked clones |
| `backup` | Directory | `/mnt/backup` | Backups only |

**Notifications, backups and API**

| Item | Value |
| --- | --- |
| Notification target | `email-alerts`, SMTP to the Mailtrap sandbox, next to the built-in `mail-to-root` |
| Matcher | `email-alerts-matcher`, every notification to `email-alerts` |
| Backup job | `ivcs-backup`: container 200, daily at 21:00, storage `backup`, snapshot mode, zstd, keep the last 3 |
| API token | `root@pam!monitoring`, privilege separated, role `PVEAuditor` (read only) |

## Running the scripts

All scripts run on the Proxmox host as root. From PowerShell in the repository folder:

```
scp -r scripts root@192.168.181.10:/root/
ssh root@192.168.181.10
bash scripts/<part folder>/<script>.sh
```

Run `scp` again after changing a script. The prompt shows where a command runs: `PS C:\...>` is Windows, `root@pve:~#` is Proxmox, `root@demo-ct:~#` is inside the container.

## Secrets

Real passwords and tokens only live in `.env` (ignored by git), on the Proxmox host in `/root/.env` (mode 600) and in Proxmox's own `/etc/pve/priv/`. The repository only has [`.env.example`](../.env.example) with fake values.

| Value | Used by |
| --- | --- |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `ALERT_EMAIL_TO`, `SMTP_FROM` | Part 4, `setup-email-alerts.sh` on the host |
| `PVE_HOST`, `PVE_TOKEN_ID`, `PVE_TOKEN_SECRET` | Part 5, the API call from Windows |

## What we did not test

- **VirtualBox.** Part 1 describes its settings (nested VT-x/AMD-V, a bridged adapter with promiscuous mode), but our lab only ran on VMware. The scripts do not depend on the hypervisor underneath.
- **Gmail.** Part 4 explains the Gmail setup, but we tested alerts with Mailtrap, because Gmail needs 2-Step Verification for an app password.
- **A cluster, Ceph, high availability or Proxmox Backup Server.** They are outside the project's scope.
