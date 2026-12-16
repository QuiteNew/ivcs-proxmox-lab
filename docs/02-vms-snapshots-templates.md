# Part 2: VMs, snapshots, clones and templates

Goal: create a small KVM virtual machine, show a snapshot and a rollback, then turn the VM into a template and clone it in both ways.

Based on the official docs:
[qm man page](https://pve.proxmox.com/pve-docs/qm.1.html),
[QEMU/KVM Virtual Machines](https://pve.proxmox.com/pve-docs/chapter-qm.html).

All commands run on the Proxmox host as root. The scripts are in [`scripts/02-vms-snapshots-templates/`](../scripts/02-vms-snapshots-templates/). Copy them over the same way as in part 1.

| VMID | Name | What it is |
| --- | --- | --- |
| 100 | `demo-vm` | The VM we install, snapshot and later turn into a template |
| 101 | `linked-clone` | Linked clone of the template |
| 102 | `full-clone` | Full clone of the template |

## 1. Get an ISO

We use Alpine Linux because the "Virtual" ISO is small and installs in a few minutes.

1. Copy the link to the **Virtual** x86_64 ISO from https://alpinelinux.org/downloads/.
2. In the GUI open the node > `local` > ISO Images > **Download from URL**, paste the link and click Query URL, then Download.

The file ends up in `/var/lib/vz/template/iso/`.

## 2. Create the VM

```
bash create-vm.sh alpine-virt-<version>-x86_64.iso
```

The script runs `qm create` with these settings:

| Option | Value | Why |
| --- | --- | --- |
| `--memory` / `--cores` | 1024 MiB, 1 core | Enough for Alpine, small enough for a nested lab |
| `--cpu` | `x86-64-v2-AES` | Same as the GUI default for new VMs |
| `--scsihw` | `virtio-scsi-single` | The docs recommend VirtIO SCSI single with IO thread on each disk |
| `--scsi0` | `local-lvm:8,iothread=1,discard=on` | New 8 GiB disk on LVM-thin; discard lets the guest free unused space |
| `--ide2` | the ISO as a CD-ROM | Installer media |
| `--net0` | `virtio,bridge=vmbr0` | Network card on the bridge from part 1 |
| `--boot` | `order=scsi0;ide2` | Boots from disk once installed, from the CD while the disk is empty |

The same VM can be made in the GUI with **Create VM** using the values above.

Start it with `qm start 100`, open the node > 100 > Console, log in as `root` and run `setup-alpine`. Choose disk `sda` and mode `sys`, then reboot. The VM now boots from its own disk.

## 3. Snapshots

A snapshot saves the state of the VM's disks (and optionally its RAM) at one moment so you can go back to it later. It works here because `local-lvm` is LVM-thin, which supports snapshots.

```
bash snapshot-demo.sh 100
```

The script:

1. Takes a snapshot called `before-change` with `qm snapshot`.
2. Lists snapshots with `qm listsnapshot`.
3. Waits while you change something in the VM, for example `touch /root/oops` or deleting a file.
4. Stops the VM, runs `qm rollback 100 before-change --start 1`, and the change is gone.
5. Deletes the snapshot with `qm delsnapshot` so the VM can become a template in the next step.

During the pause you can also show the snapshot in the GUI under 100 > Snapshots.

## 4. Templates and clones

A template is a VM that is frozen as a master copy. It cannot be started, only cloned. There are two kinds of clone:

| | Linked clone | Full clone |
| --- | --- | --- |
| Disk | Shares the template's disk, only stores its own changes | Complete independent copy |
| Speed and space | Created almost instantly, uses little space | Slower, uses the full disk size |
| Depends on the template | Yes, the template cannot be deleted while linked clones exist | No |

The docs say a clone of a normal VM is always a full copy, and a clone of a template is linked by default unless you pass `--full`. Linked clones need storage that supports them, and LVM-thin does.

```
bash template-and-clone.sh 100
```

The script shuts down VM 100, turns it into a template with `qm template`, then runs:

```
qm clone 100 101 --name linked-clone
qm clone 100 102 --name full-clone --full 1
```

Start both clones and they boot into the same Alpine system as the original.

## 5. Cleanup

```
qm stop 101; qm destroy 101 --purge
qm stop 102; qm destroy 102 --purge
qm destroy 100 --purge
```

Destroy the linked clone before the template. `--purge` also removes the VM from backup jobs and other configuration.

## Troubleshooting

- **VM does not start, "KVM virtualisation configured, but not available":** nested virtualization is not reaching the Proxmox VM. See part 1, step 1.
- **VM fails to boot with a CPU error:** the CPU type is too new for what VMware or VirtualBox passes through. Set it to `host` with `qm set 100 --cpu host`.
- **`qm shutdown` hangs:** Alpine needs the `acpid` service for a clean shutdown. The script forces a stop after 60 seconds.
