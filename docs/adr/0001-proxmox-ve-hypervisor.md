# 0001. Proxmox VE as the lab hypervisor

- Status: Accepted 2026-11-17. Proposed by Emmanuel, confirmed by Oscar
- Date: 2026-11-10

## Context

Every project runs in one lab on a shared workstation. The lab needs Windows and Linux machines, isolated virtual networks, snapshots to reset after attacks, and infrastructure as code.

## Options considered

- **Proxmox VE 9.2** (May 2026, Debian 13). Free and actively developed. Runs Windows and Linux VMs plus LXC containers, supports snapshots and isolated networks, and has a Terraform provider. It is the base for Ludus, which automates security labs such as GOAD (Game of Active Directory). Supports GPU passthrough for the model server.
- **XCP-ng.** VMs only, and less security-lab material.
- **Free ESXi.** Restricted license and uncertain availability under Broadcom.
- **Hyper-V.** Ties the host to Windows.
- **Incus.** Smaller community.

## Decision

Proxmox VE. It replaces the workstation's operating system. Manage it from a laptop browser and keep its web interface off the internet.

## Trade-offs

The workstation can no longer be used as a normal desktop. GPU passthrough needs a compatible CPU, motherboard, and IOMMU grouping, so confirm hardware before relying on it.

## Revisit when

The workstation's hardware can't run it, or the GPU can't be passed through.

## Sources

- [Proxmox VE 9.2 release](https://www.proxmox.com/en/news/press-releases/proxmox-virtual-environment-9-2)
- [Free ESXi 8.0U3e report](https://www.theregister.com/2025/04/14/vmware_free_esxi_returns/)
- [Ludus GOAD guide](https://docs.ludus.cloud/docs/environment-guides/goad)
