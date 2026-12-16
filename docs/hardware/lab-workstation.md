# Lab workstation hardware

Summary of an `lshw` inventory taken before Proxmox was installed (recorded 2026-11-18). Serial numbers, MAC addresses, IP addresses, and disk UUIDs are left out on purpose. The machine's current storage and network are in the [README](../../README.md#lab-hardware).

| Part | Model | Notes |
|---|---|---|
| Motherboard | Gigabyte B450M DS3H WIFI | BIOS F52 (2021-01-07) |
| CPU | AMD Ryzen 7 3700X | 8 cores / 16 threads. The inventory lists an IOMMU, which GPU passthrough needs; IOMMU grouping is not yet checked |
| RAM | 32 GB DDR4 | Upgraded from 16 GB (originally two 8 GB DDR4-3000 CL16 modules running at 2666 MHz), recorded 2026-12-15 |
| GPU | NVIDIA GeForce RTX 3070 (GA104) | 8 GB of video memory |
| Storage (planned) | Internal 500 GB SATA SSD + external drive | Adding an internal 500 GB SATA SSD for all VM disks, plus an external drive for ISOs/backups (recorded 2026-12-15). Original two drives below are not being wiped |
| NVMe drive at inventory | Intel SSDPEKNU010TZ, 1 TB | Not connected as of 2026-11-18 |
| USB SSD at inventory | SanDisk Extreme 55AE, 500 GB | Not connected as of 2026-11-18. Held the Linux system the inventory ran from |
| Wired network | Realtek RTL8111/8168 family | 1 Gbit/s |
| Wireless | Intel Dual Band Wireless-AC 3168 | Not used; Proxmox can't bridge over Wi-Fi |
