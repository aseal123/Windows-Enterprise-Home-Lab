# Phase 8: Break/Fix Troubleshooting Tickets

**Skills shown:** troubleshooting method, ticket documentation, AD/DNS/DHCP/GPO/firewall/Intune support

This is the most valuable part of the whole project for a help desk interview. Each scenario is written as the ticket a user would send. You break the lab on purpose, then fix it like you would on the job, and document it.

## How to run each scenario

1. Take a snapshot (`T01-before-break` and so on)
2. Do the **Break it** step
3. Log in as the user and see the symptom yourself. Screenshot the error.
4. Raise the ticket in Jira on behalf of that user (Phase 6)
5. Troubleshoot as the agent. **Try before you open the hint.** Write every check as an internal note in the Jira ticket.
6. Fix it, confirm with the user, close the ticket
7. Write it up in `tickets/` using [the template](../templates/ticket-writeup.md), e.g. `tickets/T01-account-locked-out.md`
8. Add a row to the ticket table in the README

A simple troubleshooting method to follow (and to describe in interviews):

1. **Identify** the problem: what exactly is wrong, for whom, since when, what changed?
2. **Theory**: most likely cause first (start simple: cable, typo, caps lock)
3. **Test** the theory
4. **Fix** it
5. **Verify** with the user
6. **Document** it

## Tickets checklist

Tick each one once it is fixed, resolved in Jira, and written up in `tickets/`.

- [ ] T01: Account locked out
- [ ] T02: Forgotten password
- [ ] T03: Can't open the HR folder
- [ ] T04: Wrong DNS server on the client
- [ ] T05: DNS forwarder missing
- [ ] T06: DHCP down, 169.254 address
- [ ] T07: GPO not applying (wrong OU)
- [ ] T08: Trust relationship failed
- [ ] T09: Clock out of sync
- [ ] T10: Disk full
- [ ] T11: Website blocked by firewall
- [ ] T12: Intune device not compliant
- [ ] T13: New hire onboarding
- [ ] T14: Offboarding

---

## T01: "I'm locked out of my computer"

**Break it:** On CLIENT01, type the wrong password for a user 5 times.

<details><summary>Hint and fix</summary>

- Confirm: ADUC > user > Account tab shows "Unlock account", or `Get-ADUser jsmith -Properties LockedOut,BadLogonCount,LastBadPasswordAttempt`
- Find where the bad attempts came from: Event Viewer on DC01 > Security log > **Event ID 4740** (shows the caller computer name)
- Fix: `Unlock-ADAccount jsmith` or ADUC
- In the write-up: verify identity before unlocking, and ask if they recently changed their password (old saved passwords on a phone are a common cause of repeat lockouts)
</details>

## T02: "I forgot my password"

**Break it:** Nothing to break, just pretend.

<details><summary>Hint and fix</summary>

- Verify the user's identity first (in a real job this is a written procedure)
- Reset with `scripts/Reset-LabUser.ps1` or ADUC, tick "User must change password at next logon"
- Do it while logged in as your **delegated help desk account**, not Domain Admin, and say so in the write-up
</details>

## T03: "I can't open the HR folder"

**Break it:** Have an HR user log in. Remove them from `GG-HR` in ADUC first.

<details><summary>Hint and fix</summary>

- On the client as the user: `whoami /groups`, they are missing `GG-HR`
- On DC01: `Get-ADPrincipalGroupMembership <user>`
- Fix: add them back to `GG-HR`
- Key lesson: group changes only apply after the user **signs out and back in** (their Kerberos ticket holds the old group list). `klist purge` can speed it up for some cases. Document that.
</details>

## T04: "Internet works but nothing on the company network does" (or the other way round)

**Break it:** On CLIENT01, set the DNS server manually to `8.8.8.8` (adapter properties > IPv4).

<details><summary>Hint and fix</summary>

- `ipconfig /all` shows DNS 8.8.8.8
- `nslookup dc01.lab.internal` fails (and the pfSense rule from Phase 2 blocks 8.8.8.8 too, so internet fails as well, look at the firewall log)
- Fix: set the adapter back to "Obtain DNS server address automatically", `ipconfig /flushdns`
- Lesson: domain machines must use the DC for DNS, or they cannot find the domain
</details>

## T05: "Nobody can reach websites, but files still work"

**Break it:** On DC01: `Remove-DnsServerForwarder -IPAddress 10.10.10.1 -Force`. Then on the client run `ipconfig /flushdns`.

<details><summary>Hint and fix</summary>

- Internal names resolve, external names fail, ping 8.8.8.8 still works (so it is DNS, not the internet connection)
- On DC01: `Get-DnsServerForwarder`
- Fix: `Set-DnsServerForwarder -IPAddress 10.10.10.1`, then `Clear-DnsServerCache`
- Lesson: "ping by IP works, ping by name fails" means DNS
</details>

## T06: "My computer says no internet and has a weird address"

**Break it:** On DC01: `Stop-Service DHCPServer`. On the client: `ipconfig /release` then `ipconfig /renew`.

<details><summary>Hint and fix</summary>

- Client gets a `169.254.x.x` address (APIPA) which means no DHCP server answered
- On DC01: `Get-Service DHCPServer`, Event Viewer > Applications and Services Logs > Microsoft > Windows > DHCP-Server
- Fix: `Start-Service DHCPServer`, then `ipconfig /renew` on the client
- Bonus variation: shrink the scope to 2 addresses so it runs out (`Set-DhcpServerv4Scope -ScopeId 10.10.10.0 -EndRange 10.10.10.101`) and check `Get-DhcpServerv4ScopeStatistics`
</details>

## T07: "The new policy isn't working on my PC"

**Break it:** In ADUC, move CLIENT01 from `Workstations` to the default `Computers` container. Reboot it.

<details><summary>Hint and fix</summary>

- USB blocking stops working
- On the client: `gpresult /r /scope computer`, the Workstations GPOs are missing
- Fix: move the computer back to `LAB > Computers > Workstations`, run `gpupdate /force`, reboot
- Lesson: GPOs apply by OU, and the default Computers container is not an OU, so OU-linked GPOs never reach it
</details>

## T08: "The trust relationship between this workstation and the primary domain failed"

**Break it:** In ADUC, right click CLIENT01 > **Reset Account**. Reboot CLIENT01 and try to log in as a domain user.

<details><summary>Hint and fix</summary>

- Domain logins fail with the trust relationship error
- Log in with the **local** admin account (`.\localadmin`)
- Check: `Test-ComputerSecureChannel` returns False
- Fix: `Test-ComputerSecureChannel -Repair -Credential LAB\Administrator`, reboot
- Old school fix (also worth knowing): remove from domain to a workgroup and re-join
- Lesson: this happens a lot when a PC is restored from an old image or snapshot
</details>

## T09: "I can't log in, it says something about time"

**Break it:** On CLIENT01 as local admin: `Stop-Service w32time; Set-Service w32time -StartupType Disabled`, then set the clock 10 minutes off with `Set-Date (Get-Date).AddMinutes(10)`. Try a domain login.

<details><summary>Hint and fix</summary>

- Kerberos refuses logins when clocks are more than 5 minutes apart
- Fix: `Set-Service w32time -StartupType Manual; Start-Service w32time; w32tm /resync /force`
- Check: `w32tm /query /status`
</details>

## T10: "My computer is super slow and says the disk is full"

**Break it:** On CLIENT01 as admin: `fsutil file createnew C:\Users\Public\bigfile.tmp 30000000000` (makes a ~30 GB file, adjust if your disk is smaller).

<details><summary>Hint and fix</summary>

- `Get-PSDrive C` or File Explorer shows almost no free space
- Find what is big: `Get-ChildItem C:\Users -Recurse -File -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 10 FullName, @{n='GB';e={[math]::Round($_.Length/1GB,1)}}`
- Fix: remove the file, run Disk Cleanup / Storage Sense
</details>

## T11: "I can't get to a website I need for work"

**Break it:** Uses the pfSense `BLOCKED_SITES` rule from Phase 2.

<details><summary>Hint and fix</summary>

- Other sites work, so it is not DNS or the connection as a whole
- `Test-NetConnection www.example.com -Port 443` fails
- pfSense: Status > System Logs > Firewall, find the block entry for the client's IP
- Fix: real world, check whether the block is intentional policy and get approval before changing it. Then disable or adjust the rule.
- Lesson: firewall logs tell you exactly which rule dropped the traffic
</details>

## T12: "Intune says my laptop isn't compliant and I can't get to email"

**Break it:** See Phase 7, section 8 (turn off the firewall on INTUNE01).

<details><summary>Hint and fix</summary>

- Intune > Devices > INTUNE01 > Device compliance shows which setting failed
- Fix: `Set-NetFirewallProfile -All -Enabled True`, then sync from Settings > Accounts > Access work or school
- Lesson: compliance policies plus Conditional Access is how companies block unsafe devices from company data
</details>

## T13: "New hire starting Monday" (onboarding)

**Task:** HR asks for an account for a new Sales rep.

<details><summary>Checklist</summary>

- Create the user in `LAB > Users > Sales` with the naming standard
- Add to `GG-Sales`
- Temporary password, must change at first login
- Log in as them on CLIENT01 and confirm `S:` and `H:` map correctly
- Reply to HR with what was set up (never send the password in the same message as the username)
</details>

## T14: "Employee's last day was today" (offboarding)

**Task:** Disable a departing Finance user.

<details><summary>Checklist</summary>

- Disable the account (do not delete, the company may need their files or mailbox)
- Reset the password
- Remove from all groups except Domain Users (screenshot the groups first for the record)
- Move to `LAB > Disabled Users`
- Add a description like "Disabled 2026-12-01 per ticket #123"
- `Search-ADAccount -AccountDisabled -UsersOnly` to confirm
</details>

---

## More ideas once these are done

- A user's profile is corrupted (temp profile message)
- Mapped drive shows a red X after the server was rebooted
- A shared folder was deleted, restore it from Volume Shadow Copies (Previous Versions)
- Add a second DC and break replication
- Set up Windows Server Backup and do a restore
