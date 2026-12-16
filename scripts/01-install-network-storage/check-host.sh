#!/usr/bin/env bash
# Prints a short summary of the Proxmox host after part 1.

echo "== Proxmox version"
pveversion

echo
echo "== Hardware virtualization flags (must be more than 0 to run KVM VMs)"
grep -cE 'vmx|svm' /proc/cpuinfo

echo
echo "== Bridge vmbr0"
ip -br addr show vmbr0

echo
echo "== Storage"
pvesm status
