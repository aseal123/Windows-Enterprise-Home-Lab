# Windows Enterprise Home Lab

A small business IT environment built on one PC: a pfSense firewall, a Windows Server domain controller (Active Directory, DNS, DHCP, Group Policy, file shares), a domain joined Windows 11 workstation, a Wazuh SIEM watching the Windows machines, and a cloud managed laptop in Microsoft Intune. Break/fix scenarios are worked as tickets in Jira Service Management and documented here.

**Cost:** $0 (free and evaluation software only)

![Network diagram](screenshots/network-diagram.png)

## Skills covered

| Skill | Guide |
|---|---|
| Virtualization (VMware Workstation, snapshots, virtual networks) | [Phase 1](docs/01-vmware-and-networks.md) |
| Firewall configuration (pfSense rules, aliases, NAT, logging) | [Phase 2](docs/02-pfsense-firewall.md) |
| Windows Server administration | [Phase 3](docs/03-domain-controller-dns-dhcp.md) |
| DNS and DHCP configuration | [Phase 3](docs/03-domain-controller-dns-dhcp.md) |
| Active Directory (OUs, users, groups, delegation) | [Phase 4](docs/04-users-groups-gpo-fileshares.md) |
| Group Policy and NTFS / share permissions | [Phase 4](docs/04-users-groups-gpo-fileshares.md) |
| Windows 11 deployment and domain join | [Phase 5](docs/05-windows-11-clients.md) |
| Ticketing system and help desk workflow (Jira Service Management) | [Phase 6](docs/06-ticketing-jira.md) |
| Microsoft Intune and Entra ID | [Phase 7](docs/07-intune.md) |
| Troubleshooting and documentation | [Phase 8](docs/08-troubleshooting-scenarios.md), [tickets/](tickets/) |
| Security monitoring (Wazuh SIEM), Windows LAPS, Linux server hardening | [Phase 9](docs/09-security-wazuh-laps-hardening.md) |

## Lab inventory

| VM | OS | Role | IP | vCPU / RAM |
|---|---|---|---|---|
| FW01 | pfSense CE | Firewall, router, DNS resolver | 10.10.10.1 (LAN) | 1 / 1 GB |
| DC01 | Windows Server 2025 Eval | AD DS, DNS, DHCP, file server | 10.10.10.10 | 2 / 4 GB |
| CLIENT01 | Windows 11 Enterprise Eval | Domain workstation | DHCP | 2 / 4 GB |
| WAZUH01 | Ubuntu Server 22.04 | Wazuh SIEM | 10.10.10.40 | 4 / 8 GB |
| INTUNE01 | Windows 11 Enterprise Eval | Intune managed device | VMware NAT | 2 / 4 GB |

Host: Intel i7-12700KF, 32 GB RAM, VMware Workstation Pro on Windows 10. All 5 VMs together use about 21 GB of RAM.

Ticketing: Jira Service Management (free cloud plan), worked from CLIENT01's browser.

## Screenshots

| | |
|---|---|
| ![pfSense dashboard](screenshots/02-pfsense/pfsense-dashboard.jpg) | ![pfSense console](screenshots/02-pfsense/pfsense-console-interfaces.jpg) |
| pfSense dashboard, managed from DC01 | pfSense console: WAN from VMware NAT, LAN 10.10.10.1/24 |
| ![Server Manager with AD DS and DNS](screenshots/03-dc01/server-manager-ad-ds-dns.jpg) | ![DNS forward and reverse zones](screenshots/03-dc01/dns-forward-reverse-zones.jpg) |
| DC01 running AD DS and DNS for `lab.internal` | DNS forward zone, reverse zone and PTR records |
| ![DHCP scope options](screenshots/03-dc01/dhcp-scope-options.jpg) | ![OU structure and users](screenshots/04-ad-gpo/ou-structure-sales-users.jpg) |
| DHCP scope with router, DNS and domain options | OU structure and department users built by script |
| ![Department drive GPO](screenshots/04-ad-gpo/gpo-department-drive.jpg) | ![Block USB storage GPO](screenshots/04-ad-gpo/gpo-block-usb-storage.jpg) |
| GPO mapping the S: department drive | GPO blocking USB storage on workstations |

All screenshots are listed in [screenshots/](screenshots/).

## Build guide

Each phase is a step by step guide with the commands, the reasons behind them, and a checklist.

| Phase | Guide |
|---|---|
| 0 | [Plan and hardware](docs/00-plan-and-hardware.md) |
| 1 | [VMware and lab networks](docs/01-vmware-and-networks.md) |
| 2 | [pfSense firewall](docs/02-pfsense-firewall.md) |
| 3 | [Domain controller, DNS, DHCP](docs/03-domain-controller-dns-dhcp.md) |
| 4 | [Users, groups, Group Policy, file shares](docs/04-users-groups-gpo-fileshares.md) |
| 5 | [Windows 11 client](docs/05-windows-11-clients.md) |
| 6 | [Ticketing with Jira Service Management](docs/06-ticketing-jira.md) |
| 7 | [Microsoft Intune](docs/07-intune.md) |
| 8 | [Break/fix tickets](docs/08-troubleshooting-scenarios.md) |
| 9 | [Security (Wazuh, LAPS, Linux hardening)](docs/09-security-wazuh-laps-hardening.md) |

## Scripts

| Script | What it does |
|---|---|
| [New-LabUsers.ps1](scripts/New-LabUsers.ps1) | Builds the OU structure, department security groups, and users from [users.csv](scripts/users.csv) |
| [Reset-LabUser.ps1](scripts/Reset-LabUser.ps1) | Help desk helper: shows account status, unlocks, and resets a password |
| [Get-LabHealth.ps1](scripts/Get-LabHealth.ps1) | Checks DC services, DNS, DHCP scope usage, disk space, locked out users, and dcdiag |

## Documentation

- **[guide.html](guide.html)**: the whole build guide as one page with a sidebar, copy buttons on every command, and checklists. Download it and open it in a browser
- [Lab journal](docs/lab-journal.md): a dated log of each work session, including what went wrong
- [Ticket write-up template](templates/ticket-writeup.md)
- [Screenshots](screenshots/)

## What I learned

- **Order matters on a domain controller.** Name and static IP first, then promote. I renamed DC01 after promoting it and locked myself out with a trust relationship error. Reverting to a snapshot fixed it
- **Logs beat guessing.** When the Windows installer froze, the VM's `vmware.log` and `.vmx` file showed VMware had built it as a FreeBSD machine with the wrong boot type and disk controller
- **Snapshots before every big change.** They turned two mistakes into five minute fixes instead of rebuilds
- **GPO links follow the object.** User settings link to the users' OU, computer settings link to the computers' OU
- **Plan resources first.** The first design had 8 VMs, which was too much for 32 GB of RAM. Cutting it to 5 kept every skill and made the lab run well

Full details, including every problem and fix, are in the [lab journal](docs/lab-journal.md).
