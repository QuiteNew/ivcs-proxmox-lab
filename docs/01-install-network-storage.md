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

On a Windows host, Windows itself can hold on to hardware virtualization. VMware then says **"Virtualized Intel VT-x/EPT is not supported on this platform"** when the VM starts. Answer **No** (with Yes, Proxmox installs but cannot run VMs) and fix Windows first:

1. Turn Windows features on or off: untick Hyper-V, Virtual Machine Platform, Windows Hypervisor Platform and Windows Sandbox.
2. Windows Security > Core Isolation: turn **Memory integrity** off.
3. In PowerShell **run as administrator** (the prompt shows `C:\WINDOWS\system32`): `bcdedit /set hypervisorlaunchtype off`
4. Restart the PC.
5. Check in `msinfo32`: "Virtualization-based security" says **Not enabled**, and instead of "A hypervisor has been detected" you see four "Hyper-V - ..." lines with **Yes**.

WSL and Docker Desktop do not work while this is off. To undo it later, tick the features again, turn Memory integrity on, run `bcdedit /set hypervisorlaunchtype auto` as administrator and restart.

In VMware's Customize Hardware window the hard disk is not listed yet. It is created when you click Finish (the CD/DVD advanced settings show its slot as "SCSI 0:0 (Reserved)").

## 2. Install Proxmox VE

1. Boot the VM from the ISO and choose **Install Proxmox VE (Graphical)**.
2. Accept the license and pick the 64 GB disk as the target (the default ext4 is fine).
3. Set country, time zone and keyboard.
4. Set the root password and an email address. This email is where Proxmox sends notifications (part 4).
5. Management network: set the hostname to `pve.lab.local` and keep the suggested gateway and DNS server. The installer suggests an address from VMware's DHCP range (`.128` and up). Change it to `.10` in the same subnet so it never clashes with the VMs we create later. Every PC gets its own NAT subnet. Ours is `192.168.181.0/24`, so the host is `192.168.181.10/24` with gateway and DNS `192.168.181.2`.
6. Install. The VM reboots by itself.

The black console screen of the VM asks `pve login:`. The user name there is `root`, not the hostname. We do not need that console though: open the web UI at `https://<IP>:8006` from Windows and log in as `root` with the realm **Linux PAM standard authentication**. The browser will warn about the self-signed certificate, and Proxmox shows a "No valid subscription" message on login. Both are expected in a lab. The task log also shows a red "Update package database" error right after the install, because the enterprise repository refuses us. Step 3 fixes that.

## 3. Package repositories

A fresh install uses the enterprise repository, which needs a paid subscription, so `apt update` fails on it. The docs say to disable the enterprise entries with an `Enabled: no` line and add the free `pve-no-subscription` repository in `/etc/apt/sources.list.d/proxmox.sources`.

The script [`01-update-repos.sh`](../scripts/01-install-network-storage/01-update-repos.sh) does exactly that, then runs `apt update` and `apt full-upgrade`. The same switch can be made in the GUI under Node > Updates > Repositories. The first upgrade usually installs a new kernel, so reboot afterwards (`reboot`). Running the script a second time is safe: it prints no "Disabled" lines and finds nothing to upgrade.

## 4. Network

The installer creates a Linux bridge called `vmbr0` on top of the VM's network card, which Proxmox VE 9.3 names `nic0`. VMs and containers connect to `vmbr0` and appear on the same network as the Proxmox host. Our `/etc/network/interfaces` looks like this:

```
auto lo
iface lo inet loopback

iface nic0 inet manual

auto vmbr0
iface vmbr0 inet static
        address 192.168.181.10/24
        gateway 192.168.181.2
        bridge-ports nic0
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

From PowerShell in the repository folder, copy the whole `scripts` folder to the Proxmox host (this also brings the scripts for the later parts), then log in with SSH and run them as root:

```
scp -r scripts root@192.168.181.10:/root/
ssh root@192.168.181.10
bash scripts/01-install-network-storage/check-host.sh
bash scripts/01-install-network-storage/01-update-repos.sh
reboot
bash scripts/01-install-network-storage/02-add-backup-storage.sh
bash scripts/01-install-network-storage/check-host.sh
```

After `reboot`, wait a minute and run `ssh root@192.168.181.10` again. Commands only run on Proxmox while the prompt shows `root@pve:~#`.

[`check-host.sh`](../scripts/01-install-network-storage/check-host.sh) prints the Proxmox version, whether hardware virtualization reached the Proxmox VM, the `vmbr0` address and the storage list. It is a quick way to show the result of part 1 in the presentation.

## Troubleshooting

- **VMware says "Virtualized Intel VT-x/EPT is not supported on this platform":** Windows is still using virtualization itself. Follow the Windows steps in step 1.
- **`bcdedit` says "Access is denied":** PowerShell was not started with "Run as administrator".
- **`check-host.sh` reports 0 virtualization flags:** nested virtualization is not on (see step 1). A working setup shows a number above 0 (ours shows 4 for 2 cores, because the kernel lists the flag twice per core). VMs will not start until it is, unless you untick Options > KVM hardware virtualization on each VM, which makes them very slow.
- **The web UI and SSH time out after the laptop slept:** VMware pauses the VM during sleep, and VMware's network on Windows sometimes does not come back. Proxmox itself still shows `vmbr0` UP. In PowerShell as administrator run `Restart-NetAdapter -Name "VMware Network Adapter VMnet8"` and `Restart-Service VMnetDHCP, "VMware NAT Service"`. To avoid it, suspend the VM (VM > Power > Suspend) before closing the laptop.
- **`apt update` shows 401 Unauthorized:** an enterprise repository is still enabled. Run `01-update-repos.sh` again or check Node > Updates > Repositories.
- **VMs get no network in VirtualBox:** set Promiscuous Mode to "Allow All" on the Proxmox VM's network adapter. Bridging over Wi-Fi often does not pass traffic for guests, so use a wired connection or switch to NAT.
