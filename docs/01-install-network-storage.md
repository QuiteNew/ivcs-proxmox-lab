# Part 1: Install, network and storage

Goal: a working Proxmox VE 9 host running as a VM inside VMware or VirtualBox, with a network bridge for guests and a separate storage for backups.

Based on the official docs:
[Installation](https://pve.proxmox.com/pve-docs/chapter-pve-installation.html),
[Package Repositories](https://pve.proxmox.com/wiki/Package_Repositories),
[Network Configuration](https://pve.proxmox.com/wiki/Network_Configuration),
[Storage](https://pve.proxmox.com/wiki/Storage).

## 1. Create the Proxmox VM

Proxmox runs KVM virtual machines, so the Proxmox VM itself needs hardware virtualization (Intel VT-x or AMD-V) passed through from the host. This is called nested virtualization.

| Setting | Value |
| --- | --- |
| Guest OS type | Debian 13 64-bit (or Linux 64-bit) |
| CPU | 2 cores or more |
| RAM | 8 GB (the docs ask for 2 GB for Proxmox itself, the rest is for guests) |
| Disk | 64 GB |
| Network | VMware: NAT. VirtualBox: Bridged Adapter with Promiscuous Mode set to "Allow All" |
| ISO | Proxmox VE 9 ISO from https://www.proxmox.com/en/downloads |

Turn on nested virtualization:

- **VMware:** VM Settings > Processors > tick "Virtualize Intel VT-x/EPT or AMD-V/RVI".
- **VirtualBox:** Settings > System > Processor > tick "Enable Nested VT-x/AMD-V".

On a Windows host, nested virtualization usually only works when Hyper-V, Virtual Machine Platform and Memory Integrity (Core Isolation) are turned off.

## 2. Install Proxmox VE

1. Boot the VM from the ISO and choose **Install Proxmox VE (Graphical)**.
2. Accept the license and pick the 64 GB disk as the target (the default ext4 is fine).
3. Set country, time zone and keyboard.
4. Set the root password and an email address. This email is where Proxmox sends notifications (part 4).
5. Management network: hostname `pve.lab.local`, a static IP in the VM's network, the gateway and a DNS server. Our example uses `192.168.100.10/24`. With VMware NAT the gateway is the `.2` address of the NAT subnet.
6. Install, then remove the ISO and reboot.

Open the web UI at `https://<IP>:8006` and log in as `root` with the realm **Linux PAM standard authentication**. The browser will warn about the self-signed certificate, and Proxmox shows a "No valid subscription" message on login. Both are expected in a lab.

## 3. Package repositories

A fresh install uses the enterprise repository, which needs a paid subscription, so `apt update` fails on it. The docs say to disable the enterprise entries with an `Enabled: no` line and add the free `pve-no-subscription` repository in `/etc/apt/sources.list.d/proxmox.sources`.

The script [`01-update-repos.sh`](../scripts/01-install-network-storage/01-update-repos.sh) does exactly that, then runs `apt update` and `apt full-upgrade`. The same switch can be made in the GUI under Node > Updates > Repositories.

## 4. Network

The installer creates a Linux bridge called `vmbr0` on top of the VM's network card. VMs and containers connect to `vmbr0` and appear on the same network as the Proxmox host. Our `/etc/network/interfaces` looks like this (the card is `ens33` in VMware and `enp0s3` in VirtualBox):

```
auto lo
iface lo inet loopback

iface ens33 inet manual

auto vmbr0
iface vmbr0 inet static
        address 192.168.100.10/24
        gateway 192.168.100.2
        bridge-ports ens33
        bridge-stp off
        bridge-fd 0
```

Changes made in the GUI (Node > System > Network) are staged in `/etc/network/interfaces.new` and applied with the **Apply Configuration** button. After editing the file by hand, apply it with `ifreload -a`.

## 5. Storage

A fresh install on ext4 has two storages, defined in `/etc/pve/storage.cfg`:

| Storage | Type | Path or pool | Content |
| --- | --- | --- | --- |
| `local` | Directory | `/var/lib/vz` | ISO images, container templates, backups |
| `local-lvm` | LVM-thin | `pve/data` | VM disks, container volumes |

`local-lvm` is thin provisioned, which is what makes snapshots and linked clones in part 2 possible.

For part 5 we add a separate directory storage called `backup` that only holds backups. The script [`02-add-backup-storage.sh`](../scripts/01-install-network-storage/02-add-backup-storage.sh) runs:

```
pvesm add dir backup --path /mnt/backup --content backup
```

The GUI equivalent is Datacenter > Storage > Add > Directory. In our lab this directory sits on the same virtual disk. A real setup would put backups on another disk or a NAS.

## 6. Running the scripts

Copy the scripts to the Proxmox host and run them as root:

```
scp scripts/01-install-network-storage/*.sh root@192.168.100.10:/root/
ssh root@192.168.100.10
bash 01-update-repos.sh
bash 02-add-backup-storage.sh
bash check-host.sh
```

[`check-host.sh`](../scripts/01-install-network-storage/check-host.sh) prints the Proxmox version, whether hardware virtualization reached the Proxmox VM, the `vmbr0` address and the storage list. It is a quick way to show the result of part 1 in the presentation.

## Troubleshooting

- **`check-host.sh` reports 0 virtualization flags:** nested virtualization is not on (see step 1). VMs will not start until it is, unless you untick Options > KVM hardware virtualization on each VM, which makes them very slow.
- **`apt update` shows 401 Unauthorized:** an enterprise repository is still enabled. Run `01-update-repos.sh` again or check Node > Updates > Repositories.
- **VMs get no network in VirtualBox:** set Promiscuous Mode to "Allow All" on the Proxmox VM's network adapter. Bridging over Wi-Fi often does not pass traffic for guests, so use a wired connection or switch to NAT.
