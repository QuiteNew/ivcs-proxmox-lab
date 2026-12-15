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

## Repository layout

```
scripts/       scripts for each part (one subfolder per part)
docs/          setup notes and documentation
presentation/  slides and material for the final presentation
```

## Secrets

Copy `.env.example` to `.env` and fill in your own values. `.env` is ignored by git, so never commit real passwords, API tokens or email passwords.
