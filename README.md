# IVCS Proxmox Lab

Team project for the course **Introduction to Virtualization and Container Systems (IVCS)** at [UACS](https://uacs.edu.mk/). We built a small virtualization lab on Proxmox VE: one host that runs KVM virtual machines and LXC containers, managed from the web interface, the command line and the REST API.

We had no spare server, so Proxmox VE runs as a single nested VM inside VMware Workstation on a Windows laptop. Every guide and script in this repository was tested on that lab, and the guides show the real output from our test run.

## Project parts

The project has five parts. Each part has a step by step guide in `docs/` and short shell scripts in `scripts/`, and each one builds on the one before it.

| Part | What it covers | Guide | Scripts | Presented by |
| --- | --- | --- | --- | --- |
| 1 | Nested virtualization, installing Proxmox VE, the `vmbr0` bridge, package repositories, a backup storage | [Install, network and storage](docs/01-install-network-storage.md) | [`01-install-network-storage/`](scripts/01-install-network-storage/) | Konstantin |
| 2 | A KVM VM created with `qm`, snapshot and rollback, a template with a linked and a full clone | [VMs, snapshots, clones and templates](docs/02-vms-snapshots-templates.md) | [`02-vms-snapshots-templates/`](scripts/02-vms-snapshots-templates/) | Konstantin |
| 3 | Container templates with `pveam`, an unprivileged Debian container with `pct`, VM versus container | [LXC containers](docs/03-lxc-containers.md) | [`03-lxc-containers/`](scripts/03-lxc-containers/) | Konstantin |
| 4 | The built-in monitoring graphs, notification targets and matchers, email alerts over SMTP | [Monitoring and email alerts](docs/04-monitoring-alerts.md) | [`04-monitoring-alerts/`](scripts/04-monitoring-alerts/) | Ivo |
| 5 | A scheduled backup job that reports by email, a restore test, a `pvesh`/`qm`/`pct` status report, a read-only API token | [Backups and automation](docs/05-backups-automation.md) | [`05-backups-automation/`](scripts/05-backups-automation/) | Ivo |

## Architecture

```mermaid
flowchart LR
    win["Windows 11 laptop<br/>browser, PowerShell"] --> vmware["VMware Workstation<br/>NAT 192.168.181.0/24"]
    vmware --> pve["Proxmox VE 9.3.1<br/>192.168.181.10"]
    pve --> vms["KVM VMs 100 to 102<br/>Alpine 3.25.1"]
    pve --> ct["LXC container 200<br/>Debian 13.6"]
    pve -- "alerts and backup reports" --> mail["Mailtrap sandbox"]
```

VMware passes Intel VT-x through to the Proxmox VM, which is what lets KVM run inside it. The container needs no VT-x because it uses the Proxmox kernel. VMs and the container sit on the bridge `vmbr0` and get their addresses from VMware's DHCP. The [project documentation](docs/README.md) has the full diagram and every address, ID and storage of the lab.

## What we measured

Numbers from our own test run, all documented in the guides:

| Test | Result |
| --- | --- |
| Hardware virtualization inside the Proxmox VM | 4 VT-x flags for 2 vCPUs |
| Linked clone versus full clone (`lvs`) | The linked clone adds almost no space; template and full clone together use about 0.37 GiB |
| Container start time (`time pct start 200`) | 1.7 seconds |
| Container memory use | 27 MB of 512 MB |
| Kernel inside the container (`uname -r`) | `7.0.14-34-pve`, the same as the host |
| Backup of container 200 with zstd | 651 MiB packed into 193 MB in 52 seconds, report arrived by email |
| API call from Windows with a read-only token | Listed all four guests, cannot change anything |

## Tools and versions

| Tool | Version | Used for |
| --- | --- | --- |
| Proxmox VE | 9.3.1 (Debian 13, kernel 7.0.14) | The platform: web UI, `qm`, `pct`, `pveam`, `pvesm`, `pvesh`, `vzdump`, `pveum` |
| VMware Workstation Pro | 26H1 | Runs the Proxmox VM with nested virtualization |
| Alpine Linux | 3.25.1 (virt ISO) | Guest OS of the VMs in part 2 |
| Debian container template | 13.6 standard | Guest OS of the container in part 3 |
| Mailtrap Email Testing | Free plan | SMTP sandbox for the alert emails |
| Windows PowerShell, OpenSSH, curl.exe | Built into Windows 11 | SSH, `scp` and API calls from the laptop |

## Setup requirements

- Host PC with a CPU that supports hardware virtualization (Intel VT-x or AMD-V), enabled in BIOS/UEFI
- At least 16 GB RAM on the host (the Proxmox VM gets 8 GB) and about 80 GB free disk space (the Proxmox VM has a 65 GB disk)
- VMware Workstation or Oracle VirtualBox, with nested virtualization enabled for the Proxmox VM
- On Windows: Hyper-V, Virtual Machine Platform and Memory integrity turned off, otherwise nested virtualization does not work (see part 1)
- Proxmox VE 9 ISO from https://www.proxmox.com/en/downloads (we used 9.3)
- An SMTP account for the alert emails in part 4 (we used a free Mailtrap sandbox)

We tested on VMware only. Part 1 describes the VirtualBox settings, but we did not run the lab on VirtualBox.

## Quick start

1. Set up the Proxmox VM and install Proxmox VE: [part 1](docs/01-install-network-storage.md), steps 1 and 2.
2. Copy the scripts to the host and log in:
   ```
   scp -r scripts root@<proxmox-ip>:/root/
   ssh root@<proxmox-ip>
   ```
3. Follow the guides in order, part 1 to 5. Each one says which script to run and what the result should look like.

All scripts run on the Proxmox host as root and check before they create anything, so running one twice does no harm.

## Deliverables

- [Project documentation (Word)](docs/IVCS-Proxmox-Lab-Documentation.docx): requirements and tools, the design analysis (what, why and how), a usage tutorial with screenshots, the problems we fixed and the LLM tools reflection
- [Presentation (PowerPoint)](presentation/IVCS-Proxmox-Lab.pptx): 10 slides, one per part with the presenter's name and the demo commands in the speaker notes, ending with the LLM tool reflection
- [Project documentation overview](docs/README.md): architecture, lab inventory and where the secrets live

## Project structure

```
README.md                           this file
.env.example                        fake values, copy to .env
docs/
  README.md                         project documentation: architecture, lab inventory, secrets
  IVCS-Proxmox-Lab-Documentation.docx  full documentation: requirements, analysis, tutorial, LLM reflection
  01-install-network-storage.md     install, network bridge, storage
  02-vms-snapshots-templates.md     VMs, snapshots, clones, templates
  03-lxc-containers.md              LXC containers
  04-monitoring-alerts.md           graphs and email alerts
  05-backups-automation.md          scheduled backups and scripts
scripts/
  01-install-network-storage/       01-update-repos.sh, 02-add-backup-storage.sh, check-host.sh
  02-vms-snapshots-templates/       create-vm.sh, snapshot-demo.sh, template-and-clone.sh
  03-lxc-containers/                create-container.sh
  04-monitoring-alerts/             setup-email-alerts.sh
  05-backups-automation/            create-backup-job.sh, status-report.sh
presentation/
  IVCS-Proxmox-Lab.pptx             10 slides, one per part, with speaker notes and demo commands
```

## Roadmap

Finished items are crossed off.

- ~~Repository skeleton: README, gitignore, env example, folders~~
- ~~Part 1: install guide and scripts for repositories, backup storage and a host check~~
- ~~Part 2: guide and scripts to create a VM with `qm`, take and roll back a snapshot, make a template and clone it~~
- ~~Test parts 1 and 2 on our lab host (Proxmox VE 9.3.1 in VMware Workstation, Alpine 3.25.1 VM)~~
- ~~Part 3: guide and script to download a container template and create an LXC container with `pct`~~
- ~~Test part 3 on our lab host (Debian 13.6 container)~~
- ~~Part 4: guide for the monitoring graphs and a script that sets up SMTP email alerts~~
- ~~Test part 4 on our lab host (alerts through a Mailtrap sandbox)~~
- ~~Part 5: guide and scripts for a scheduled backup job, a restore, a `pvesh`/`qm`/`pct` status report and a read-only API token~~
- ~~Test part 5 on our lab host (backup with email, restore, status report, API call from Windows)~~
- ~~Project documentation: architecture, lab inventory and secrets overview~~
- ~~Documentation (.docx) with requirements, analysis, usage tutorial and LLM tools reflection~~
- ~~Presentation (.pptx), 10 slides ending with the LLM tool reflection~~
- ~~Konstantin and Ivo each write their own reflection (documentation section 6.3, last slide)~~

## Secrets

Copy `.env.example` to `.env` and fill in your own values. `.env` is ignored by git, so never commit real passwords, API tokens or email passwords. On the Proxmox host the SMTP login lives in `/root/.env` (mode 600) and in Proxmox's own `/etc/pve/priv/`.

## Team

| Name | GitHub | Parts |
| --- | --- | --- |
| Konstantin Pandilovski | [@QuiteNew](https://github.com/QuiteNew) | 1. Install, network and storage; 2. VMs, snapshots, clones and templates; 3. LXC containers |
| Ivo Sardzoski-Teovski | [@IvoT7](https://github.com/IvoT7) | 4. Monitoring and email alerts; 5. Backups and automation |
