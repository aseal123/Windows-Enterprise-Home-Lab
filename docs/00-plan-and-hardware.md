# Phase 0: Plan, Hardware, and Downloads

Read this whole page before installing anything. It sets up the names, addresses and folders every other guide uses.

## The goal

Build a small "company network" on one PC that looks like what a help desk tech supports at a real small business:

- A **firewall** (pfSense) between the company network and the internet
- A **Windows Server domain controller** running Active Directory, DNS, DHCP and file shares
- A **Windows 11 workstation** joined to the domain and managed with Group Policy
- A **SIEM** (Wazuh) that collects security logs from the Windows machines and raises alerts
- A **cloud managed laptop** enrolled in Microsoft Intune
- A **ticketing system** (Jira Service Management, free cloud version) where every task and fix gets logged as a ticket

Then you break things on purpose, fix them, and write each one up like a real ticket. That last part is what interviewers care about most.

**Why only 5 VMs?** The first plan had 8. Fewer VMs means less RAM, less to maintain, and a lab you actually finish. The ticketing system runs in the cloud and is used from CLIENT01's browser, which is how most real help desks work now anyway.

## Host PC (checked 2026-11-21)

| Part | What you have | Is it enough? |
|---|---|---|
| CPU | Intel i7-12700KF, 12 cores / 20 threads | Plenty |
| RAM | 32 GB | Enough for all 5 VMs (see the RAM note below) |
| Lab storage | V: "HomeLab", 960 GB SSD over USB, 894 GB usable | Holds every VM and ISO with lots of room |
| C: drive | 37 GB free | Too tight, do not put VMs here |
| Windows | Windows 10 **Home** | Home cannot run Hyper-V, so the hypervisor is VMware Workstation Pro (free) |

> Note: Windows reports that a hypervisor is already running on this PC (usually from Core Isolation / Memory Integrity, or WSL). VMware Workstation still works fine alongside it.

## Folders on your PC

| Folder | What goes there |
|---|---|
| `V:\VMs\` | One subfolder per virtual machine |
| `V:\ISOs\` | Installer ISO files |
| This repo | Guides, notes, scripts, screenshots, ticket write-ups |

ISOs and VM files are **never** committed to GitHub (the `.gitignore` blocks them).

## Network plan

```
Internet
   |
VMware NAT network (VMnet8)  <- pfSense WAN gets an address here automatically
   |                \
   |                 INTUNE01   Windows 11, Entra joined, managed by Intune (cloud only)
   |
FW01 (pfSense)  WAN: DHCP from VMware   LAN: 10.10.10.1
   |
LAB-LAN (VMware "LAN segment", 10.10.10.0/24, isolated from your home network)
   |-- DC01        10.10.10.10            AD DS, DNS, DHCP, file shares
   |-- WAZUH01     10.10.10.40            Ubuntu + Wazuh SIEM
   |-- CLIENT01    DHCP (.100 to .200)    Windows 11, domain joined
```

INTUNE01 sits on the VMware NAT network directly, since it only talks to Microsoft's cloud.

### IP address plan

| Range | Use |
|---|---|
| 10.10.10.1 | pfSense LAN (default gateway) |
| 10.10.10.2 to .49 | Servers (static) |
| 10.10.10.50 to .99 | Reservations (printers, special devices) |
| 10.10.10.100 to .200 | DHCP pool for workstations |
| 10.10.10.201 to .254 | Spare |

### Names

| Thing | Name |
|---|---|
| AD domain | `lab.internal` |
| NetBIOS name | `LAB` |
| Domain controller | `DC01` |
| Firewall | `FW01` |
| SIEM server | `WAZUH01` (web address `wazuh.lab.internal`) |
| Workstation | `CLIENT01` |
| Intune device | `INTUNE01` |
| Ticketing | Jira Service Management (cloud), project `LAB IT Help Desk` |

**Why `.internal`?** In 2024 ICANN reserved `.internal` for private networks, so it will never clash with a real website. The old habit of using `.local` causes problems because Macs and printers use `.local` for Bonjour/mDNS. This is a good one sentence answer if an interviewer asks why you named the domain that way.

## VM sizing

| VM | OS | vCPU | RAM | Disk (thin) | Network |
|---|---|---|---|---|---|
| FW01 | pfSense CE | 1 | 1 GB | 16 GB | NAT + LAB-LAN |
| DC01 | Windows Server 2025 Eval | 2 | 4 GB | 60 GB | LAB-LAN |
| CLIENT01 | Windows 11 Enterprise Eval | 2 | 4 GB | 64 GB | LAB-LAN |
| WAZUH01 | Ubuntu Server 22.04 LTS | 4 | 8 GB | 60 GB | LAB-LAN |
| INTUNE01 | Windows 11 Enterprise Eval | 2 | 4 GB | 64 GB | NAT |

"Thin" means the disk file only grows as it fills up, so the real space used is much smaller than the "Disk" column.

**RAM:** all 5 VMs together use about 21 GB. Your PC needs about 6 GB for itself, which leaves about 26 GB for VMs, so it fits. To keep things snappy, leave INTUNE01 off unless you are doing Phase 7, and leave WAZUH01 off until Phase 9. A normal session (FW01, DC01, CLIENT01) uses only about 9 GB.

## Storage plan

Real space used on disk, after installs and Windows Updates (estimates):

| VM | Space used | Snapshot room | Total to plan for |
|---|---|---|---|
| FW01 | 3 GB | 1 GB | 4 GB |
| DC01 | 25 GB | 10 GB | 35 GB |
| CLIENT01 | 28 GB | 10 GB | 38 GB |
| WAZUH01 | 20 GB (grows with logs) | 5 GB | 25 GB |
| INTUNE01 | 28 GB | 5 GB | 33 GB |
| **All 5 VMs** | | | **about 135 GB** |
| ISO files | | | about 20 GB |

Snapshots grow every time you change something, especially after Windows Updates. Delete old snapshots once a phase is done and working (keep `clean-install` and the latest `Px-done`).

**Where it all goes:** everything lives on the V: lab SSD (894 GB). The full lab with snapshots and ISOs is about 155 GB, so there is lots of spare room. Leave C: alone.

**USB drive tips:**

- Keep it plugged into a USB 3 port (usually blue or marked "SS") for speed
- Shut down or suspend all VMs before unplugging it, or the VMs can be corrupted
- If Windows gives it a different letter one day, change it back to V: in Disk Management, otherwise VMware will not find the VMs

## Downloads (all free)

Download these on your **host PC** (some ask for a name and email on a form). Save the ISOs to `V:\ISOs\`.

| Software | Where | Notes |
|---|---|---|
| VMware Workstation Pro | Broadcom support portal (free account) | Free for personal use. Installs on your PC like a normal app |
| pfSense CE | Netgate website, "Netgate Installer", the **AMD64 ISO IPMI/Virtual Machines** version | Needs internet during install, the VM gets it through VMware NAT |
| Windows Server 2025 Evaluation | Microsoft Evaluation Center | 180 day trial, pick the ISO, English (United States) |
| Windows 11 Enterprise Evaluation | Microsoft Evaluation Center | 90 day trial. One ISO is used for both CLIENT01 and INTUNE01 |
| Ubuntu Server 22.04 LTS | releases.ubuntu.com/22.04, **Server install image** (file name contains `live-server`) | For WAZUH01. 22.04 is a version the Wazuh installer officially supports, see Phase 9 |

Nothing to download for Wazuh or Jira yet. Wazuh installs inside WAZUH01 with one command (Phase 9), and Jira is a website you sign up for (Phase 6).

**Trial clocks:** Windows Server gives you 180 days and Windows 11 gives you 90. That is plenty, but do not leave the lab sitting for months half built. If a Windows VM expires you can rebuild it from the guide, which is good practice anyway.

## Snapshot habit

Before every phase, and before every "break it" scenario, take a VMware snapshot:

- Name it like `P3-before-AD-install` or `T04-before-break`
- If something goes badly wrong, revert and try again

## Documentation habit (the part that gets you hired)

As you go:

1. Take screenshots of key screens and save them to `screenshots/<phase-folder>/` with clear names (see [screenshots/README.md](../screenshots/README.md)).
2. After each work session, add a short entry to [lab-journal.md](lab-journal.md): what you did, what broke, how you fixed it.
3. Log every task as a ticket in Jira once Phase 6 is done, and write up the interesting ones in `tickets/` using [the ticket template](../templates/ticket-writeup.md).

**Before you commit a screenshot**, check it does not show passwords, product keys, your public IP address, your personal email, or your Microsoft tenant's admin email. Crop or blur if needed.

## Order of work

| Phase | Guide | Rough time |
|---|---|---|
| 1 | [VMware and lab networks](01-vmware-and-networks.md) | 1 hour |
| 2 | [pfSense firewall](02-pfsense-firewall.md) | 2 hours |
| 3 | [Domain controller, DNS and DHCP](03-domain-controller-dns-dhcp.md) | 2 to 3 hours |
| 4 | [Users, groups, Group Policy, file shares](04-users-groups-gpo-fileshares.md) | 3 hours |
| 5 | [Windows 11 client](05-windows-11-clients.md) | 2 hours |
| 6 | [Ticketing with Jira Service Management](06-ticketing-jira.md) | 1 to 2 hours |
| 7 | [Microsoft Intune](07-intune.md) | 3 hours (do it in one stretch, the trial is short) |
| 8 | [Break/fix tickets](08-troubleshooting-scenarios.md) | Ongoing, one or two per session |
| 9 | [Security: Wazuh, LAPS, Linux hardening](09-security-wazuh-laps-hardening.md) | 4 hours (any time after Phase 5) |

## Done when

- [x] Checked PC specs and picked VMware Workstation Pro
- [x] Lab SSD set up as `V:` with `VMs` and `ISOs` folders
- [x] Downloaded the pfSense CE installer to `V:\ISOs`
- [x] Downloaded Windows Server 2025 Evaluation to `V:\ISOs`
- [x] Downloaded Windows 11 Enterprise Evaluation to `V:\ISOs`
- [x] Downloaded Ubuntu Server 22.04 LTS to `V:\ISOs`
- [ ] Password manager ready for lab passwords (never in this repo)
