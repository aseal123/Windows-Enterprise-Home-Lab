# Phase 9: Security (Wazuh SIEM, Windows LAPS, Linux Hardening)

**Skills shown:** security monitoring (SIEM), log analysis, Windows LAPS, least privilege, Linux hardening (SSH keys, ufw, fail2ban)

This phase adds the security work a help desk actually touches: looking up a PC's local admin password safely, spotting brute force logins and suspicious account changes in logs, and locking down a Linux server. Do it any time after Phase 5.

---

## Part A: Windows LAPS (local admin passwords)

**The problem:** if every PC has the same local admin password and one PC gets compromised, they all are. **Windows LAPS** (built into Windows Server 2025 and Windows 11) gives every PC its own random local admin password, rotates it, and stores it in AD. Help desk staff look it up when they need to fix a machine that is off the domain (like Scenario T08).

On DC01 (PowerShell as Domain Admin):

```powershell
# 1. Add the LAPS attributes to AD
Update-LapsADSchema

# 2. Let computers in the Workstations OU write their own password to AD
$ws = "OU=Workstations,OU=Computers,OU=LAB,DC=lab,DC=internal"
Set-LapsADComputerSelfPermission -Identity $ws

# 3. Let the help desk group read those passwords (least privilege, not Domain Admins only)
Set-LapsADReadPasswordPermission -Identity $ws -AllowedPrincipals "LAB\GG-HelpDesk"
```

Then make a GPO `WS - LAPS` linked to `LAB > Computers > Workstations`:

`Computer Configuration > Policies > Administrative Templates > System > LAPS`

| Setting | Value |
|---|---|
| Configure password backup directory | Enabled, **Active Directory** |
| Password Settings | Enabled, complexity: large + small letters + numbers + specials, length 15, age 30 days |
| Name of administrator account to manage | Enabled, `localadmin` (the local account you made in Phase 5) |

On CLIENT01: `gpupdate /force`, then `Invoke-LapsPolicyProcessing`.

Look up the password (as your help desk account):

```powershell
Get-LapsADPassword -Identity CLIENT01 -AsPlainText
```

Or in ADUC: open CLIENT01's properties > **LAPS** tab. Rotate it on demand with `Reset-LapsPassword` on the client, or the "Expire now" button in ADUC.

Screenshot the LAPS tab **with the password blurred**. Write-up idea: redo Scenario T08 (trust relationship failed), but this time log in with the LAPS password instead of a password you remembered.

---

## Part B: Wazuh SIEM (WAZUH01)

A SIEM collects logs from every machine in one place and raises alerts. Wazuh is free and open source.

### 1. Create the VM

| Setting | Value |
|---|---|
| ISO | Ubuntu Server 22.04 LTS (the `live-server` ISO) |
| Name / location | `WAZUH01`, `V:\VMs\WAZUH01` |
| CPU / RAM | 4 vCPU, 8 GB (Wazuh's recommended size, 4 GB is the bare minimum) |
| Disk | 60 GB |
| Network | LAN segment `LAB-LAN` |
| IP | static `10.10.10.40`, gateway `10.10.10.1`, DNS `10.10.10.10` |

During the Ubuntu installer:

- On the network screen, edit the adapter's IPv4 to **Manual**:
  - Subnet `10.10.10.0/24`, Address `10.10.10.40`, Gateway `10.10.10.1`
  - Name servers `10.10.10.10`, Search domains `lab.internal`
- Server name `wazuh01`
- Tick **Install OpenSSH server**

If you missed the network step, set it afterwards in `/etc/netplan/` (check the adapter name with `ip a`, often `ens33`):

```yaml
network:
  version: 2
  ethernets:
    ens33:
      dhcp4: false
      addresses: [10.10.10.40/24]
      routes:
        - to: default
          via: 10.10.10.1
      nameservers:
        addresses: [10.10.10.10]
        search: [lab.internal]
```

```bash
sudo netplan apply
```

The `wazuh.lab.internal` DNS record was made on DC01 in Phase 3. Check it from CLIENT01 with `Resolve-DnsName wazuh.lab.internal`. From CLIENT01 you can now SSH in instead of using the VMware console: `ssh youruser@wazuh.lab.internal`

Before installing, check the Wazuh docs "Quickstart" page to confirm 22.04 is still a supported OS and which version is current.

### 2. Install (all-in-one)

```bash
sudo apt update && sudo apt upgrade -y
curl -sO https://packages.wazuh.com/4.x/wazuh-install.sh
sudo bash ./wazuh-install.sh -a
```

It takes 10 to 20 minutes. At the end it prints the **admin username and password** for the dashboard. Put them in your password manager, never in this repo.

From CLIENT01 browse to `https://wazuh.lab.internal` and log in.

### 3. Deploy agents

In the Wazuh dashboard: **Agents > Deploy new agent**. It builds the exact install command for you.

| Machine | Agent type | Server address |
|---|---|---|
| DC01 | Windows (MSI) | `10.10.10.40` |
| CLIENT01 | Windows (MSI) | `10.10.10.40` |

Run the generated command (PowerShell as admin on Windows, `sudo` on Linux), then start the service it names. Both should show **Active** in the dashboard. Screenshot that list.

### 4. Detections to trigger and document

For each one: do it, find the alert in **Threat Hunting / Security events**, screenshot it, and **note the rule ID and description shown in the alert**.

| # | Do this | What it simulates |
|---|---|---|
| S1 | On CLIENT01, type a wrong domain password 5+ times (this also locks the account, see T01) | Password guessing / brute force |
| S2 | On DC01, add a normal user to **Domain Admins**, then remove them | Privilege escalation, a big red flag |
| S3 | On DC01, create a new user and then disable it | Account changes a SOC would review |
| S4 | From CLIENT01, `ssh fakeuser@wazuh.lab.internal` with wrong passwords several times (before Part C locks SSH down) | SSH brute force against a Linux server (the Wazuh server watches its own logs too) |
| S5 | On WAZUH01, `sudo nano /etc/hosts` and add a comment line | File integrity monitoring (Wazuh checks key files on a schedule, so the alert can take a while) |

Help desk angle for your write-ups: Wazuh shows **which computer** the failed logins came from and **when**. That is exactly what you need for the "I keep getting locked out" ticket.

---

## Part C: Harden WAZUH01 (Linux)

Do these in order. The SSH lockdown comes last so the fail2ban test (which needs password logins) still works.

### 1. Firewall (ufw)

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH
sudo ufw allow 443/tcp     # Wazuh dashboard
sudo ufw allow 1514/tcp    # agents send their logs here
sudo ufw allow 1515/tcp    # new agents register here
sudo ufw enable
sudo ufw status verbose
```

Open only the ports the server actually needs, and know what each one is for. Check the agents still show **Active** in the dashboard afterwards. If one drops off, a port is missing.

### 2. fail2ban

```bash
sudo apt install -y fail2ban
sudo systemctl enable --now fail2ban
sudo fail2ban-client status sshd
```

Ubuntu turns on the SSH jail by default. Trigger it with several failed password logins from CLIENT01, then check `sudo fail2ban-client status sshd` shows CLIENT01's IP as banned. Unban it with `sudo fail2ban-client set sshd unbanip <ip>`.

### 3. Automatic security updates

```bash
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

### 4. SSH keys instead of passwords

On CLIENT01 (PowerShell, as your normal user):

```powershell
ssh-keygen -t ed25519
type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh youruser@wazuh.lab.internal "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
ssh youruser@wazuh.lab.internal     # should log in without asking for your account password
```

Only once key login works, turn off password logins on WAZUH01:

```bash
echo "PasswordAuthentication no" | sudo tee /etc/ssh/sshd_config.d/00-hardening.conf
echo "PermitRootLogin no"        | sudo tee -a /etc/ssh/sshd_config.d/00-hardening.conf
sudo sshd -t && sudo systemctl restart ssh
```

(The file starts with `00-` on purpose: SSH uses the first value it reads, and some Ubuntu installs ship a later file that turns passwords back on.)

Prove it: from a machine without the key, `ssh youruser@wazuh.lab.internal` should fail with `Permission denied (publickey)`. Screenshot.

---

## Stretch ideas

- **DMZ:** add a third pfSense interface (`10.10.20.0/24`) with a public facing web server that cannot reach the LAN. Firewall rule exercise plus segmentation.
- **Microsoft Defender:** on CLIENT01, download the harmless EICAR test file and document the Defender alert and quarantine.
- **Audit policy GPO:** turn on Advanced Audit Policy for logon events and account management so Windows logs (and Wazuh) capture more.

## Done when

- [ ] LAPS passwords stored in AD and readable by `GG-HelpDesk`
- [ ] Wazuh running with 2 active agents (DC01 and CLIENT01)
- [ ] At least 4 of the S1 to S5 detections captured with rule IDs
- [ ] WAZUH01: key only SSH, ufw on, fail2ban banned a test IP
- [ ] Screenshots (passwords blurred), journal entry
