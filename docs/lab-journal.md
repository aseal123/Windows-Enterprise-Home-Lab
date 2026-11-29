# Lab Journal

A running log of every work session. Newest at the top. Keep entries short and honest, including what went wrong. "It broke and here is how I figured out why" is more impressive than "everything worked."

Copy this block for each session:

```
## YYYY-MM-DD: Phase N, short title

**Did:**
-

**Problems and how I fixed them:**
-

**Learned:**
-

**Next time:**
-
```

---

## 2026-11-22: Phase 4, users, groups and Group Policy

**Did:**
- Ran `New-LabUsers.ps1` to build the OU tree (`LAB > Users / Computers / Groups / Service Accounts / Disabled Users`), the department groups and 15 users from `users.csv`
- Created and linked three GPOs: `USR - Department Drive` (maps S:), `USR - Screen Lock` (both on the Users OU) and `WS - Block USB Storage` (on the Workstations OU)

**Problems and how I fixed them:**
- The user script stopped with "CSV not found: C:\LabScripts\users.csv". The script looks for its CSV in its own folder, and I had only copied the `.ps1` files to DC01. Checked the folder with `dir`, copied the CSV across, and it ran

**Learned:**
- Read the error message first. It told me the exact path it was looking in
- User settings GPOs link to the OU the users are in, computer settings GPOs link to the OU the computers are in. Linking to the wrong one is a classic "GPO not applying" ticket

**Next time:**
- Department file shares with NTFS permissions, then Phase 5 (CLIENT01)

## 2026-11-21: Phase 3, DC01 (AD, DNS, DHCP)

**Did:**
- Built DC01 on Windows Server 2025, set a static IP of 10.10.10.10, and finished the pfSense web wizard from DC01's browser
- Installed AD DS and created the `lab.internal` domain (NetBIOS `LAB`)
- Added a DNS forwarder to pfSense, a reverse lookup zone, and records for FW01 and WAZUH01
- Installed DHCP, authorized it in AD, and made the `10.10.10.100` to `.200` scope with router, DNS server and domain name options

**Problems and how I fixed them:**
- **The Windows installer froze.** I read the VM's `vmware.log` and `.vmx` file and found VMware had made the VM as FreeBSD (it remembered my choice from the pfSense VM), with old BIOS boot and the wrong disk controller. I deleted it and rebuilt it as Windows Server with UEFI
- **VMware asked for a product key.** That was VMware's "Easy Install". I picked "I will install the operating system later" and attached the ISO myself
- **Could not log in after renaming the server.** I renamed the PC to DC01 after promoting it to a domain controller, and then even `LAB\Administrator` got "The security database on the server does not have a computer account for this workstation trust relationship". I reverted to my snapshot, renamed it first, then promoted it
- **"Install-WindowsFeature is not recognized".** I was in Command Prompt, not PowerShell. The prompt had no `PS` in front
- **"InterfaceAlias specified more than once".** Two PowerShell commands got pasted onto one line. Running them one at a time fixed it

**Learned:**
- Snapshots before big changes saved me a full rebuild
- Order matters on a DC: name, static IP, then promote. Never rename a DC afterwards
- Log files tell you what the GUI does not. The `.vmx` file showed the wrong guest OS straight away
- A DHCP server has to be authorized in AD before it hands out addresses on a domain network

**Next time:**
- Phase 4: OUs, users, groups and GPOs

## 2026-11-21: Phase 2, pfSense firewall (FW01)

**Did:**
- Built FW01 with two network adapters: WAN on VMware NAT and LAN on a new isolated LAN segment, `LAB-LAN`
- Installed pfSense CE 2.9.2. WAN got its address by DHCP from VMware NAT, LAN set to 10.10.10.1/24 from the console menu
- Finished the setup wizard in the web interface from DC01 and changed the admin password

**Problems and how I fixed them:**
- There is no computer on the LAN side until DC01 exists, so the web interface had to wait until Phase 3. I set the LAN address from the console first

**Learned:**
- WAN and LAN are just two network cards. Matching VMware's adapters to pfSense's `em0` and `em1` is the first thing to check if nothing works

**Next time:**
- Phase 3: DC01

## 2026-11-21: Planning change, cut the lab to 5 VMs

**Did:**
- Cut the plan from 8 VMs to 5: FW01 (pfSense), DC01, CLIENT01, WAZUH01 and INTUNE01
- Dropped the osTicket server (HELPDESK01), the second workstation (CLIENT02) and the nested Hyper-V host (HV01)
- Switched ticketing to Jira Service Management's free cloud plan, worked from CLIENT01's browser
- Downloaded Ubuntu Server 22.04 LTS (the `live-server` ISO) for WAZUH01

**Problems and how I fixed them:**
- The first plan was too heavy for one PC. A friend who built a similar lab warned that too many VMs would not run well, so I cut it down to the machines that show the skills I need

**Learned:**
- A lab you finish beats a bigger lab you abandon. Plan resources (RAM, disk) before building, not after
- Ticketing does not need its own server. Most help desks use a cloud tool like Jira or ServiceNow from their normal PC

**Next time:**
- Phase 2: build FW01, create the LAB-LAN segment, and install pfSense CE

## 2026-11-21: Phase 1, VMware and downloads

**Did:**
- Installed VMware Workstation Pro (free for personal use). It installed with no warnings, even though Windows already has its hypervisor running
- Downloaded the ISOs: pfSense CE (the Netgate Installer, "AMD64 ISO IPMI/Virtual Machines" version), Windows Server 2025 Evaluation, Windows 11 Enterprise Evaluation, and Ubuntu Server (I grabbed 26.04 by mistake at first, then swapped it for 22.04 LTS, which Wazuh supports)

**Problems and how I fixed them:**
- I tried to create the LAB-LAN network in Phase 1, but there was nowhere to make it. VMware only lets you create a LAN segment from inside a VM's network adapter settings, so it has to wait until the first VM (FW01) exists in Phase 2

**Learned:**
- ISOs are downloaded on the host and used as each VM's virtual install disc. Software like Wazuh gets installed inside the VMs later
- A LAN segment is a fully isolated virtual switch. Using one instead of a bridged or host-only network means the lab's DHCP server can never hand out addresses on my real home network
- The Netgate site offers several pfSense installers. The "Virtual Machines" ISO is the one for VMware

**Next time:**
- Phase 2: build FW01, create the LAB-LAN segment, and install pfSense CE

## 2026-11-21: Phase 0, planning

**Did:**
- Checked my PC: i7-12700KF, 32 GB RAM, 111 GB free SSD for VMs, Windows 10 Home
- Picked VMware Workstation Pro as the main hypervisor, since Windows 10 Home cannot run Hyper-V
- Planned the network (10.10.10.0/24 behind pfSense), the names, and the VM sizes

- Wiped my old 960 GB school SSD (USB enclosure), set it up as one NTFS drive `V:` "HomeLab", and made `V:\VMs` and `V:\ISOs`. The full lab is about 230 GB, so everything fits

**Problems and how I fixed them:**
- The SSD did not show up in File Explorer. Disk Management showed it as an old Windows install drive (EFI, MSR, recovery and data partitions) with no drive letter on the data partition. I cleared it with `Clear-Disk`, made a new GPT partition table and one NTFS partition, and set the letter to V:

**Learned:**
- A drive can be connected and healthy but still hidden if no partition on it has a drive letter. `Get-Disk` and `Get-Partition` show it even when File Explorer does not
- Windows 10 Home has no Hyper-V, so VMware Workstation is the hypervisor for the whole lab
- `.internal` is reserved for private networks, so it is a safer domain name than `.local`

**Next time:**
- Download the ISOs and install VMware (Phase 1)
