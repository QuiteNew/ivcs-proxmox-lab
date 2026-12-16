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
- At least 16 GB RAM on the host (8 GB or more given to the Proxmox VM) and about 100 GB free disk space
- VMware Workstation (Player or Pro) or Oracle VirtualBox, with nested virtualization enabled for the Proxmox VM
- Proxmox VE ISO from https://www.proxmox.com/en/downloads
- An SMTP account for the alert emails in part 4

## Project structure

Planned layout. Files not built yet may still change name.

```
README.md
.env.example                        fake values, copy to .env
docs/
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
presentation/                       slides for the final presentation
```

## Roadmap

Finished items are crossed off.

- [x] ~~Repository skeleton: README, gitignore, env example, folders~~
- [x] ~~Part 1: install guide and scripts for repositories, backup storage and a host check~~
- [x] ~~Part 2: guide and scripts to create a VM with `qm`, take and roll back a snapshot, make a template and clone it~~
- [x] ~~Test parts 1 and 2 on our lab host (Proxmox VE 9.3.1 in VMware Workstation, Alpine 3.25.1 VM)~~
- [x] ~~Part 3: guide and script to download a container template and create an LXC container with `pct`~~
- [x] ~~Test part 3 on our lab host (Debian 13.6 container)~~
- [x] ~~Part 4: guide for the monitoring graphs and a script that sets up SMTP email alerts~~
- [x] ~~Test part 4 on our lab host (alerts through a Mailtrap sandbox)~~
- [x] ~~Part 5: guide and scripts for a scheduled backup job, a restore, a `pvesh`/`qm`/`pct` status report and a read-only API token~~
- [x] ~~Test part 5 on our lab host (backup with email, restore, status report, API call from Windows)~~
- [ ] Presentation slides

## Secrets

Copy `.env.example` to `.env` and fill in your own values. `.env` is ignored by git, so never commit real passwords, API tokens or email passwords.
