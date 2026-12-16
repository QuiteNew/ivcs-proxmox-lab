# Part 3: LXC containers

Goal: download a container template, create an LXC container with `pct`, and show how a container differs from the VM in part 2.

Based on the official docs:
[Proxmox Container Toolkit](https://pve.proxmox.com/pve-docs/chapter-pct.html),
[pct man page](https://pve.proxmox.com/pve-docs/pct.1.html),
[pveam man page](https://pve.proxmox.com/pve-docs/pveam.1.html).

Commands run in the SSH window on the Proxmox host (`root@pve:~#`). The script is in [`scripts/03-lxc-containers/`](../scripts/03-lxc-containers/).

## VM or container?

| | KVM virtual machine (part 2) | LXC container (part 3) |
| --- | --- | --- |
| Kernel | Its own kernel, on emulated hardware | Shares the Proxmox host's kernel |
| Install | Boot an ISO and run an installer | Unpack a ready-made template |
| Start time | Tens of seconds | A few seconds |
| Overhead | More RAM and disk | Very little |
| Runs | Any OS (Linux, Windows, ...) | Linux only |

The docs put it this way: containers "use the kernel of the host system that they run on, instead of emulating a full operating system".

## 1. Container templates

A container is not installed from an ISO. It is created from a template: a packed root filesystem of a Linux distribution. `pveam` manages them:

```
pveam update                          # refresh the list of templates
pveam available --section system      # list the distribution templates
pveam download local <template>       # download one to the "local" storage
pveam list local                      # show the downloaded templates
```

In the GUI the same list is under `local` > CT Templates > **Templates**. Downloaded templates are stored in `/var/lib/vz/template/cache/`.

## 2. Create the container

```
bash scripts/03-lxc-containers/create-container.sh
```

The script picks the newest Debian 13 template for the host's CPU type, downloads it if needed, asks twice for a root password (at least 5 characters) and runs `pct create`. The CPU type matters: the template list also has `arm64` templates for ARM machines, and those do not run on our `amd64` host.

| Option | Value | Why |
| --- | --- | --- |
| CT ID | `200` | VMs and containers share one ID range, so we keep containers at 200 and up |
| `--hostname` | `demo-ct` | Name inside the container |
| `--unprivileged` | `1` | Root inside the container is not root on the host. The docs call this the default and safer option; privileged containers "should only be used in trusted environments" |
| `--features` | `nesting=1` | Debian uses systemd, which needs nesting to isolate its services (the GUI turns this on for unprivileged containers too) |
| `--cores` / `--memory` / `--swap` | 1 core, 512 MB, 512 MB | Debian runs fine with this |
| `--rootfs` | `local-lvm:4` | 4 GiB root disk on LVM-thin |
| `--net0` | `name=eth0,bridge=vmbr0,ip=dhcp` | Network card on the bridge from part 1, address from DHCP |
| `--start` | `1` | Start right after creating it |

The same container can be made in the GUI with **Create CT** using the values above. Running the script again stops with "Container 200 already exists".

## 3. Look inside

```
pct enter 200
```

`pct enter` opens a root shell in the container straight from the host, no password needed. Try:

```
hostname          # demo-ct
uname -r          # the same kernel version as the Proxmox host
ip -br addr       # eth0 got an address from DHCP
free -m           # 512 MB of memory
exit              # back to root@pve
```

`uname -r` is the clearest demo: it prints the Proxmox host's kernel (run `uname -r` on the host to compare), because a container has no kernel of its own. The Alpine VM from part 2 shows its own kernel instead.

You can also log in through 200 > Console in the browser as `root` with the password you chose.

## 4. Start time

```
pct stop 200
time pct start 200
```

The container is up again in a few seconds, compared with the tens of seconds a VM needs to boot. On 200 > Summary the memory graph shows how little RAM it uses.

Our test run: `pct start` took 1.7 seconds (`real 0m1.722s`), the running container used 27 MB of its 512 MB, and inside it `uname -r` printed `7.0.14-34-pve`, the same as the host. The Alpine VM from part 2 runs its own kernel (`7.3.9-0-virt`).

## 5. Cleanup

```
pct stop 200
pct destroy 200 --purge
```

`--purge` also removes the container from backup jobs and other configuration. Keep the container if you want to use it in part 5 (backups).

## Troubleshooting

- **"No Debian 13 template found":** run `pveam update` and check the output of `pveam available --section system`.
- **The password is refused:** it needs at least 5 characters. The script asks again until it is long enough and typed the same twice.
- **An `arm64` template was downloaded by mistake:** remove it with `pveam remove local:vztmpl/<file name>` (see `pveam list local`).
- **`ip -br addr` shows no IPv4 address on eth0:** check that `vmbr0` works (part 1, `check-host.sh`) and that the VMware NAT DHCP service is running.
