# Phase 5: Windows 11 Domain Client (CLIENT01)

**Skills shown:** Windows 11 deployment, domain join, Group Policy verification, end user troubleshooting tools

## 1. Create the VM

| Setting | Value |
|---|---|
| ISO | Windows 11 Enterprise Evaluation |
| Guest OS | Windows 11 x64 |
| Name / location | `CLIENT01`, `V:\VMs\CLIENT01` |
| CPU / RAM | 2 vCPU, 4 GB |
| Disk | 64 GB, single file |
| Network | LAN segment `LAB-LAN` |

**If VMware asks for a product key**, go back and choose **I will install the operating system later**, then attach the ISO in **Settings > CD/DVD** (same fix as DC01 in Phase 3).

Windows 11 needs a TPM chip. VMware adds a virtual TPM automatically for Windows 11 VMs, and that requires the VM to be encrypted. When asked, choose **"Only the files needed to support a TPM are encrypted"** (fastest option) and save the encryption password in your password manager. You need it if you ever move the VM.

## 2. Install Windows

- Choose **I don't have a product key** if asked (it is an evaluation)
- On the network screen, the VM is on LAB-LAN and DC01 is handing out DHCP, so it should get an address. Windows 11 setup prefers a Microsoft account. Choose the option for a **domain join / local account** instead (wording changes between builds, look for "Sign-in options" > "Domain join instead"). Create a local admin account called `localadmin`.
- Install VMware Tools, reboot, snapshot `clean-install`

## 3. Check networking before joining

```powershell
ipconfig /all
```

You should see:

- IPv4 address in 10.10.10.100 to .200
- Default gateway 10.10.10.1
- DNS server 10.10.10.10
- Connection-specific DNS suffix `lab.internal`

If the address starts with `169.254`, DHCP failed. That is Scenario T06 in the troubleshooting guide, so remember what it looks like.

```powershell
nslookup dc01.lab.internal
Test-NetConnection dc01.lab.internal -Port 389    # LDAP, needed to join
```

Screenshot `ipconfig /all`.

## 4. Join the domain

GUI way: **Settings > System > About > Domain or workgroup > Change...** Rename to `CLIENT01`, choose Domain: `lab.internal`, enter `LAB\Administrator` when asked, reboot.

PowerShell way (as Administrator):

```powershell
Rename-Computer -NewName "CLIENT01"
# reboot, then:
Add-Computer -DomainName "lab.internal" -Credential LAB\Administrator -Restart
```

On DC01, confirm the computer appears in `LAB > Computers > Workstations` (thanks to `redircmp` in Phase 4). Screenshot that.

## 5. Log in as a domain user and verify policy

Log in as one of the script's users, e.g. `LAB\` followed by a username from `users.csv` (first initial + last name). You will be forced to change the password.

Verify:

```powershell
whoami
whoami /groups          # shows the GG-department group
gpresult /r             # lists the GPOs that applied
```

- Is `S:` mapped? Is `H:` mapped to only your department?
- Open `S:` and confirm you only see your own department folder (Access-Based Enumeration)
- Plug in a USB stick (VM > Removable Devices): access denied
- Wait 10 minutes idle: the screen locks

Save `gpresult /h C:\gp.html` and screenshot the "Applied GPOs" section.

## 6. Install RSAT for help desk tools

On CLIENT01, as an admin:

```powershell
Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0
```

Now ADUC runs on the workstation, which is how a help desk tech actually works (you do not log into the DC for daily tasks). Test the delegated help desk account from Phase 4, step 7 here.

## 7. Good to know: cloning Windows VMs

This lab has one domain client. If you ever want a second one, build it fresh rather than copying CLIENT01. Cloning a Windows machine without running **Sysprep** first creates duplicate SIDs, which is a real world mistake worth knowing about for interviews.

## Done when

- [ ] CLIENT01 gets DHCP, joined to `lab.internal`, sits in the Workstations OU
- [ ] Domain user logs in, mapped drives and GPOs verified with `gpresult`
- [ ] RSAT installed, help desk delegation tested
- [ ] Snapshot `P5-done`, screenshots, journal entry
