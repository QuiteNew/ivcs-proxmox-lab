# IVCS Proxmox Lab

Team project for the course **Introduction to Virtualization and Container Systems (IVCS)**.

We run Proxmox VE as a single nested VM inside VMware Workstation or VirtualBox and use it to manage KVM virtual machines and LXC containers.

## Project parts

1. **Install, network and storage**: installing Proxmox VE in a nested VM, configuring the network bridge and adding storage.
2. **VMs, snapshots, clones and templates**: creating KVM VMs, taking and restoring snapshots, cloning, and turning a VM into a template.
3. **LXC containers**: downloading container templates, creating and managing LXC containers.
4. **Monitoring and email alerts**: using the built-in monitoring graphs and setting up email notifications over SMTP.
5. **Backups and scripting**: scheduled backups (vzdump) and automation with `pvesh` and `qm` scripts.

## Setup requirements

- Host PC with a CPU that supports hardware virtualization (Intel VT-x or AMD-V), enabled in BIOS/UEFI
- At least 16 GB RAM on the host (the Proxmox VM gets 8 GB) and about 80 GB free disk space (the Proxmox VM has a 65 GB disk)
- VMware Workstation or Oracle VirtualBox, with nested virtualization enabled for the Proxmox VM
- On Windows: Hyper-V, Virtual Machine Platform and Memory integrity turned off, otherwise nested virtualization does not work (see part 1)
- Proxmox VE 9 ISO from https://www.proxmox.com/en/downloads (we used 9.3)
- An SMTP account for the alert emails in part 4 (we used a free Mailtrap sandbox)

Our lab ran Proxmox VE 9.3.1 in VMware Workstation Pro on Windows 11. The [project documentation](docs/README.md) has the architecture and every value of the lab.

## Quick start

1. Set up the Proxmox VM and install Proxmox VE: [part 1](docs/01-install-network-storage.md), steps 1 and 2.
2. Copy the scripts to the host and log in:
   ```
   scp -r scripts root@<proxmox-ip>:/root/
   ssh root@<proxmox-ip>
   ```
3. Follow the guides in order, part 1 to 5. Each one says which script to run and what the result should look like.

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
- Konstantin and Ivo each write their own reflection (documentation section 6.3, last slide)

## Secrets

Copy `.env.example` to `.env` and fill in your own values. `.env` is ignored by git, so never commit real passwords, API tokens or email passwords.
