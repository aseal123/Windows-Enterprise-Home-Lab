# Phase 2: pfSense Firewall (FW01)

**Skills shown:** firewall configuration, routing/NAT, firewall rules and logging, network troubleshooting

pfSense sits between LAB-LAN and the internet, the same job a FortiGate, Palo Alto or SonicWall does at a real company. The ideas (interfaces, rules read top to bottom, NAT, logs) carry over to every brand.

## 1. Create the VM

In VMware: **File > New Virtual Machine > Custom**.

| Setting | Value |
|---|---|
| Installer | pfSense Netgate Installer ISO from `V:\ISOs` |
| Guest OS | Other > FreeBSD 14 64-bit (or the newest FreeBSD 64-bit listed) |
| Name / location | `FW01`, `V:\VMs\FW01` |
| CPU / RAM | 1 CPU, 1 GB |
| Disk | 16 GB, single file |
| Network adapter 1 | **NAT** (this becomes WAN) |

Before powering on: **Settings > Add > Network Adapter**, set the new adapter to **LAN segment > LAB-LAN** (create the segment as described in Phase 1). Adapter 1 = WAN, adapter 2 = LAN.

## 2. Install

1. Power on and follow the Netgate Installer. It uses the WAN adapter to reach the internet and download pfSense CE, which works because adapter 1 is on VMware NAT.
2. When asked, choose **pfSense CE** (the free edition).
3. Accept the default disk layout (ZFS is fine), let it install, then reboot and remove the ISO (VM Settings > CD/DVD > uncheck Connected).

## 3. Assign interfaces and the LAN address (console)

At the pfSense console menu:

1. If interfaces are not already assigned, choose **1) Assign Interfaces**. Say **no** to VLANs. WAN is the first adapter (`em0` or `vmx0`), LAN is the second (`em1` or `vmx1`). Tip: the WAN one will already show an IP from VMware like `192.168.x.x`.
2. Choose **2) Set interface(s) IP address**, pick **LAN**:
   - IPv4: `10.10.10.1`
   - Subnet bit count: `24`
   - Upstream gateway: none (just press Enter)
   - IPv6: none
   - Enable DHCP server on LAN: **n** (the domain controller will do DHCP)
   - Revert to HTTP: **n**

Screenshot: the console menu showing WAN and LAN addresses. Save as `screenshots/02-pfsense/pfsense-console-interfaces.jpg`.

## 4. First login (from DC01)

There is nothing else on LAB-LAN yet. You will open the pfSense web page from DC01 in Phase 3, step 2. When you get there:

1. Browse to `https://10.10.10.1` and accept the certificate warning (pfSense uses a self signed certificate).
2. The default login is listed in the pfSense documentation (it is the well known `admin` account). Change the password in the wizard.
3. Setup wizard:
   - Hostname `FW01`, domain `lab.internal`
   - Leave DNS servers blank (pfSense's own DNS Resolver will be used)
   - Time zone `America/Vancouver`
   - WAN: DHCP. **Uncheck "Block RFC1918 Private Networks"**. In this lab the "internet side" of pfSense is VMware's NAT network, which itself uses a private address range.
   - LAN: keep `10.10.10.1/24`
   - Set a strong admin password and store it in a password manager

## 5. Check it works

From DC01 later (or the pfSense web page now):

- **Diagnostics > Ping** `8.8.8.8` from WAN: replies mean pfSense has internet
- **Diagnostics > DNS Lookup** `microsoft.com`: an answer means pfSense's DNS Resolver works

Screenshot: the pfSense dashboard. Save as `screenshots/02-pfsense/pfsense-dashboard.jpg`.

## 6. Firewall exercises (do these after Phase 5, once you have a client)

Do each one, test it, screenshot it, and add a line to the lab journal.

### 6a. Make an alias

**Firewall > Aliases > Add**

- Name `LAB_SERVERS`, type Host(s), entries `10.10.10.10` (DC01) and `10.10.10.40` (WAZUH01)

Aliases are named groups of addresses, so rules stay readable.

### 6b. Force everyone to use internal DNS

Real companies do this so nobody can bypass DNS filtering by typing `8.8.8.8` into their network settings.

**Firewall > Rules > LAN**, add these two rules **above** the default "allow LAN to any" rule:

| # | Action | Protocol | Source | Destination | Port | Log |
|---|---|---|---|---|---|---|
| 1 | Pass | TCP/UDP | `LAB_SERVERS` | any | 53 (DNS) | no |
| 2 | Block | TCP/UDP | LAN net | any | 53 (DNS) | **yes** |

Test from CLIENT01:

```powershell
nslookup microsoft.com            # works, goes to DC01 (same subnet, never touches the firewall)
nslookup microsoft.com 8.8.8.8    # times out, blocked by rule 2
```

Then open **Status > System Logs > Firewall** and find the blocked packet. Screenshot the log entry.

Why this works: CLIENT01 talks to DC01 directly on the same switch. DC01 forwards outside lookups to pfSense, which rule 1 allows. Anything else trying to reach port 53 out on the internet hits rule 2.

### 6c. Block a website

1. **Firewall > Aliases > Add**: name `BLOCKED_SITES`, type Host(s), entry a hostname such as `www.example.com`
2. **Firewall > Rules > LAN**: Block, any protocol, source LAN net, destination `BLOCKED_SITES`, log enabled, placed above the default allow rule
3. Test from CLIENT01 in a browser, then find it in the firewall log

Note for your write-up: blocking by hostname only blocks the IP addresses that name resolves to, and big sites change IPs often. Real companies use DNS filtering or a web filter for this. Knowing the limits of a tool is a good interview point.

### 6d. Back up the config

**Diagnostics > Backup & Restore > Download configuration as XML**. Store the file **outside** this repo. It contains password hashes and should never go on GitHub.

## Done when

- [ ] pfSense installed, WAN has an address, LAN is 10.10.10.1/24
- [ ] Admin password changed
- [ ] DNS block rule tested and seen in logs
- [ ] Website block tested
- [ ] Config backup saved outside the repo
- [ ] Screenshots and journal entry
