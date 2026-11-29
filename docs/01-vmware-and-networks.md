# Phase 1: VMware Workstation and the Lab Networks

**Skills shown:** virtualization (VMware), virtual networking

## 1. Install VMware Workstation Pro

1. Make a free Broadcom account and download **VMware Workstation Pro** for Windows from the Broadcom support portal.
2. Run the installer with default options. If it offers "Windows Hypervisor Platform (WHP)" support, accept it. Your PC already runs the Windows hypervisor, so VMware needs WHP to coexist with it.
3. Reboot if asked.
4. Open VMware Workstation, go to **Edit > Preferences > Workspace** and set the **Default location for virtual machines** to `V:\VMs`.

> If VMware shows a warning about "Device/Credential Guard" or "Hyper-V", that is the Windows hypervisor mentioned in Phase 0. Recent VMware versions run on top of it, so you do not need to change anything.

Screenshot: VMware's **Help > About** window showing the version. Save as `screenshots/01-vmware/vmware-version.jpg`.

## 2. The folders

`V:\VMs` and `V:\ISOs` were created when the lab SSD was set up. If they are ever missing:

```powershell
New-Item -ItemType Directory -Force V:\VMs, V:\ISOs
```

Move your downloaded ISOs into `V:\ISOs`.

## 3. Understand the two networks

| Network | VMware type | What it does |
|---|---|---|
| **NAT (VMnet8)** | Built in | Shares your PC's internet connection. VMs on it get an address from VMware's own DHCP. Only pfSense WAN and INTUNE01 use it. |
| **LAB-LAN** | LAN segment | A private virtual switch with nothing else on it. No internet, no DHCP, not connected to your home network. pfSense is the only way out. |

Why a LAN segment and not "Host-only"? A LAN segment is a pure isolated switch, so the lab's DHCP server can never hand out addresses on your real home network. That is exactly the kind of "think before you plug it in" detail worth mentioning in an interview.

## 4. Create the LAB-LAN segment (you do this in Phase 2)

Nothing to do yet. VMware only lets you make a LAN segment from inside a VM's settings, and you have no VMs yet. You will do these steps when you build the pfSense VM in Phase 2:

1. VM **Settings > Network Adapter**
2. Choose **LAN segment**
3. Click **LAN Segments... > Add**, name it `LAB-LAN`, OK
4. Pick `LAB-LAN` from the dropdown

Every lab VM after that just picks `LAB-LAN` from the same dropdown.

## 5. VM settings checklist (every VM)

- Store it in `V:\VMs\<VMNAME>`
- Disk: **Store virtual disk as a single file**, do not pre-allocate
- Remove the sound card and printer from the hardware list (less to go wrong)
- Install **VMware Tools** after the OS is installed (VM menu > Install VMware Tools) for proper screen sizing and drivers
- Take a snapshot called `clean-install` once the OS and VMware Tools are installed

## Done when

- [x] VMware Workstation is installed and opens
- [x] Default VM folder is `V:\VMs`
- [x] ISOs are in `V:\ISOs`
- [x] Screenshot saved
- [x] Lab journal entry written
