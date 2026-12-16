# Part 2: VMs, snapshots, clones and templates

Goal: create a small KVM virtual machine, show a snapshot and a rollback, then turn the VM into a template and clone it in both ways.

Based on the official docs:
[qm man page](https://pve.proxmox.com/pve-docs/qm.1.html),
[QEMU/KVM Virtual Machines](https://pve.proxmox.com/pve-docs/chapter-qm.html).

All commands run on the Proxmox host as root, in the SSH window (`root@pve:~#`). The scripts are in [`scripts/02-vms-snapshots-templates/`](../scripts/02-vms-snapshots-templates/) and were already copied over with the whole `scripts` folder in part 1. Anything typed inside a VM goes into the VM's Console in the browser instead.

| VMID | Name | What it is |
| --- | --- | --- |
| 100 | `demo-vm` | The VM we install, snapshot and later turn into a template |
| 101 | `linked-clone` | Linked clone of the template |
| 102 | `full-clone` | Full clone of the template |

## 1. Get an ISO

We use Alpine Linux because the "Virtual" ISO is small and installs in a few minutes.

1. On https://alpinelinux.org/downloads/ find the **Virtual** box, right-click **x86_64** and copy the link. It should contain `alpine-virt` and end in `x86_64.iso`.
2. In the GUI open the node > `local` > ISO Images > **Download from URL**, paste the link and click Query URL, then Download. The task ends with "TASK OK".

The file ends up in `/var/lib/vz/template/iso/`. We tested with `alpine-virt-3.25.1-x86_64.iso`.

## 2. Create the VM

```
bash scripts/02-vms-snapshots-templates/create-vm.sh alpine-virt-3.25.1-x86_64.iso
```

Running it a second time stops with "VM 100 already exists", so it never overwrites a VM.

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

Start it with `qm start 100`, then open 100 > Console in the browser. At `localhost login:` type only `root` (no password yet) and run `setup-alpine`. Press Enter for the defaults except:

| Question | Answer |
| --- | --- |
| Hostname | `demo-vm` |
| Root password | a password, twice |
| Mirror | `1` |
| Setup a user | `no` |
| Disk to use | `sda` |
| How to use it | `sys` |
| Erase the disk | `y` |

When it says the installation is complete, run `reboot`. The login prompt now says `demo-vm login:`, which shows the VM booted from its own disk.

## 3. Snapshots

A snapshot saves the state of the VM's disks (and optionally its RAM) at one moment so you can go back to it later. It works here because `local-lvm` is LVM-thin, which supports snapshots.

Keep the SSH window and the VM console side by side for this one.

```
bash scripts/02-vms-snapshots-templates/snapshot-demo.sh
```

The script:

1. Takes a snapshot called `before-change` with `qm snapshot`.
2. Lists snapshots with `qm listsnapshot`.
3. Waits while you change something in the VM, for example `touch /root/oops` or deleting a file.
4. Stops the VM, runs `qm rollback 100 before-change --start 1`, and the change is gone.
5. Deletes the snapshot with `qm delsnapshot` so the VM can become a template in the next step.

During the pause you can also show the snapshot in the GUI under 100 > Snapshots. After the rollback, log in to the VM again and `ls /root`: the file is gone. The line "skipping guest filesystem freeze" is normal, it only applies when the QEMU guest agent is installed in the VM.

## 4. Templates and clones

A template is a VM that is frozen as a master copy. It cannot be started, only cloned. There are two kinds of clone:

| | Linked clone | Full clone |
| --- | --- | --- |
| Disk | Shares the template's disk, only stores its own changes | Complete independent copy |
| Speed and space | Created almost instantly, uses little space | Slower, uses the full disk size |
| Depends on the template | Yes, the template cannot be deleted while linked clones exist | No |

The docs say a clone of a normal VM is always a full copy, and a clone of a template is linked by default unless you pass `--full`. Linked clones need storage that supports them, and LVM-thin does.

```
bash scripts/02-vms-snapshots-templates/template-and-clone.sh
```

The script shuts down VM 100, turns it into a template with `qm template` (its disk is renamed to `base-100-disk-0`), then runs:

```
qm clone 100 101 --name linked-clone
qm clone 100 102 --name full-clone --full 1
```

The linked clone is ready at once. The full clone copies all 8 GiB, which takes about a minute. LVM prints warnings that the thin pool has no autoextend and that the disks add up to more than the pool (3 × 8 GiB on a pool of about 20 GiB). That is thin provisioning: disks only use space for data actually written, so it is fine in the lab as long as the pool does not fill up.

Start both clones with `qm start 101` and `qm start 102`. They boot into the same Alpine system as the original, even with the same hostname `demo-vm`.

To show the difference between the clones, run `lvs pve`:

```
  LV              VG  Attr       LSize   Pool Origin          Data%
  base-100-disk-0 pve Vri-a-tz-k   8.00g data                 3.42
  data            pve twi-aotz-- <20.59g                      1.81
  vm-101-disk-0   pve Vwi-aotz--   8.00g data base-100-disk-0 3.42
  vm-102-disk-0   pve Vwi-aotz--   8.00g data                 1.23
```

- The linked clone `vm-101-disk-0` has the template as its **Origin**. Its Data% matches the template because it reads the template's blocks, but those blocks are stored only once.
- The full clone `vm-102-disk-0` has no origin. It is its own copy (a bit smaller than the template because empty blocks were skipped while copying).
- The pool `data` uses 1.81% of 20.59 GiB, about 0.37 GiB. That is the template (about 0.27 GiB) plus the full clone (about 0.10 GiB). The linked clone adds almost nothing.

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
