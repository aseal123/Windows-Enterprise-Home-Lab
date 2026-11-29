# Phase 3: Domain Controller, DNS and DHCP (DC01)

**Skills shown:** Windows Server administration, Active Directory Domain Services, DNS, DHCP, PowerShell

You can do every step in the GUI (Server Manager) instead of PowerShell. A good approach: do it in the GUI the first time and screenshot it, then look at the PowerShell version so you understand both. The commands are here so you can rebuild quickly.

## 1. Create the VM and install Windows Server

| Setting | Value |
|---|---|
| ISO | Windows Server 2025 Evaluation |
| Guest OS | Windows Server 2025 (or Windows Server 2022 if your VMware version does not list 2025) |
| Name / location | `DC01`, `V:\VMs\DC01` |
| CPU / RAM | 2 vCPU, 4 GB |
| Disk | 60 GB, single file |
| Network | LAN segment `LAB-LAN` |

**Check the Guest OS screen carefully.** VMware remembers the last choice you made (FreeBSD, from pfSense). If you leave it on FreeBSD, the VM gets settings Windows cannot use (old BIOS boot, the wrong disk controller) and the Windows installer hangs. Pick **Microsoft Windows > Windows Server 2025** (or 2022), and on the firmware screen pick **UEFI**. If you already made the VM with the wrong type, delete it (**VM > Manage > Delete from Disk**) and make it again.

**If VMware asks for a product key:** that is VMware's "Easy Install" trying to set Windows up for you. Go back to the screen that asks for the installer disc and choose **I will install the operating system later**. Finish the wizard, then open the VM's **Settings > CD/DVD**, pick **Use ISO image file**, browse to the Server ISO in `V:\ISOs`, and tick **Connect at power on**. The evaluation ISO never needs a key. If Windows Setup itself asks for one, click **I don't have a product key**.

During setup choose **Windows Server 2025 Standard Evaluation (Desktop Experience)**. "Desktop Experience" gives you the normal Windows desktop. Set a strong local Administrator password.

After first login: install VMware Tools, reboot, and take a snapshot named `clean-install`.

## 2. Static IP, name, and a first look at pfSense

Open **PowerShell as Administrator**:

```powershell
# Find the adapter name (usually Ethernet0)
Get-NetAdapter

# Static IP. DNS points at pfSense for now so Windows Update works.
New-NetIPAddress -InterfaceAlias "Ethernet0" -IPAddress 10.10.10.10 -PrefixLength 24 -DefaultGateway 10.10.10.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet0" -ServerAddresses 10.10.10.1

# Set time zone
Set-TimeZone -Id "Pacific Standard Time"

# Rename and reboot
Rename-Computer -NewName "DC01" -Restart
```

After the reboot, open Edge and go to `https://10.10.10.1` to finish the pfSense wizard (Phase 2, step 4). Then run Windows Update until it is clean, and snapshot again.

## 3. Install Active Directory and create the domain

**Before you start:** run `hostname` and make sure it says `DC01`. Never rename a server after it becomes a domain controller. The domain records the server under its old name, and after a rename even `LAB\Administrator` cannot log in ("The security database on the server does not have a computer account for this workstation trust relationship"). If that happens, revert to your snapshot from before this step and do it in the right order.

Take a snapshot called `P3-before-AD-install` now.

```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

Install-ADDSForest `
    -DomainName "lab.internal" `
    -DomainNetbiosName "LAB" `
    -InstallDns
```

It asks for a **Safe Mode Administrator (DSRM) password**. This is the break glass password for repairing AD. Store it in your password manager. The server reboots by itself.

After the reboot you log in as `LAB\Administrator`.

Check it worked:

```powershell
Get-ADDomain | Select-Object DNSRoot, NetBIOSName, DomainMode
Get-ADDomainController | Select-Object HostName, IPv4Address, IsGlobalCatalog
Get-DnsClientServerAddress -InterfaceAlias "Ethernet0"   # should now be 127.0.0.1 (set by the promotion)
```

Screenshot: Server Manager dashboard showing AD DS and DNS, and **Active Directory Users and Computers** open. Save under `screenshots/03-dc01/`.

## 4. DNS

The DC is now the DNS server for the domain. Two things to add:

```powershell
# Send internet lookups to pfSense (which resolves them on the internet)
Set-DnsServerForwarder -IPAddress 10.10.10.1

# Reverse lookup zone so IP -> name lookups work (nslookup stops saying "UnKnown")
Add-DnsServerPrimaryZone -NetworkId "10.10.10.0/24" -ReplicationScope Domain

# Records for the other servers
Add-DnsServerResourceRecordA -ZoneName "lab.internal" -Name "fw01" -IPv4Address 10.10.10.1 -CreatePtr
Add-DnsServerResourceRecordA -ZoneName "lab.internal" -Name "wazuh" -IPv4Address 10.10.10.40 -CreatePtr    # for WAZUH01, built in Phase 9
```

Also add a PTR record for DC01 itself: open **DNS Manager**, right click the DC01 A record in `lab.internal`, Properties, tick **Update associated pointer (PTR) record**, OK.

Test:

```powershell
Resolve-DnsName dc01.lab.internal
Resolve-DnsName microsoft.com       # proves the forwarder works
nslookup 10.10.10.10                # proves the reverse zone works
```

Screenshot: DNS Manager with the forward and reverse zones expanded.

## 5. DHCP

```powershell
Install-WindowsFeature DHCP -IncludeManagementTools

# Create the local DHCP security groups and restart the service
netsh dhcp add securitygroups
Restart-Service DHCPServer

# Authorize this DHCP server in Active Directory (stops rogue DHCP servers)
Add-DhcpServerInDC -DnsName "dc01.lab.internal" -IPAddress 10.10.10.10

# Tell Server Manager the post install setup is done (clears the yellow warning flag)
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\ServerManager\Roles\12" -Name ConfigurationState -Value 2

# Scope: hand out .100 to .200 with an 8 day lease
Add-DhcpServerv4Scope -Name "LAB-LAN Clients" `
    -StartRange 10.10.10.100 -EndRange 10.10.10.200 `
    -SubnetMask 255.255.255.0 -LeaseDuration 8.00:00:00 -State Active

# Options: gateway, DNS server, DNS suffix
Set-DhcpServerv4OptionValue -ScopeId 10.10.10.0 `
    -Router 10.10.10.1 -DnsServer 10.10.10.10 -DnsDomain "lab.internal"

Get-DhcpServerv4Scope
Get-DhcpServerv4OptionValue -ScopeId 10.10.10.0
```

Why authorize? A DHCP server that is not authorized in AD will not hand out addresses on a domain network. It is Windows' protection against someone plugging in a rogue DHCP server. Good interview fact.

Screenshot: the DHCP console showing the scope and its options.

**Later exercise (after Phase 5):** make a DHCP reservation so a device always gets the same address. Find CLIENT01's MAC with `Get-DhcpServerv4Lease -ScopeId 10.10.10.0`, then:

```powershell
Add-DhcpServerv4Reservation -ScopeId 10.10.10.0 -IPAddress 10.10.10.50 -ClientId "00-0C-29-XX-XX-XX" -Name "CLIENT01-reserved"
```

Run `ipconfig /release` and `ipconfig /renew` on the client and watch it move to .50. Then remove the reservation.

## 6. Health check

Run the lab health script from this repo (copy the `scripts` folder to `C:\LabScripts` on DC01 first):

```powershell
Set-ExecutionPolicy -Scope Process Bypass
C:\LabScripts\Get-LabHealth.ps1
```

And the built in AD diagnostic:

```powershell
dcdiag /q          # no output means no errors
```

## Done when

- [ ] DC01 has static IP 10.10.10.10 and is named DC01
- [ ] Domain `lab.internal` exists and you can log in as `LAB\Administrator`
- [ ] DNS forwarder and reverse zone set, test lookups work
- [ ] DHCP authorized, scope active with router/DNS/suffix options
- [ ] `dcdiag /q` is clean
- [ ] Snapshot `P3-done`, screenshots, journal entry
