# Phase 4: Users, Groups, Group Policy and File Shares

**Skills shown:** Active Directory administration, Group Policy, NTFS/share permissions, delegation, PowerShell

This is the phase most help desk interviews ask about: creating users, resetting passwords, unlocking accounts, adding people to groups, and fixing "I can't get to the shared drive."

## 1. OU structure

Organizational Units (OUs) are folders in AD. They matter because Group Policy and delegated permissions are applied to OUs.

```
lab.internal
└── LAB
    ├── Users
    │   ├── IT
    │   ├── HR
    │   ├── Finance
    │   └── Sales
    ├── Computers
    │   ├── Workstations
    │   └── Servers
    ├── Groups
    ├── Service Accounts
    └── Disabled Users
```

The script in the next step builds all of this for you. Before running it, create one OU by hand in **Active Directory Users and Computers** (ADUC) so you know how: right click the domain > New > Organizational Unit. Delete it afterwards or let the script use it.

## 2. Create users and department groups with the script

Copy the repo's `scripts` folder to `C:\LabScripts` on DC01, then:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
C:\LabScripts\New-LabUsers.ps1
```

It reads `users.csv` (fake employees), creates the OU tree, a security group per department (`GG-IT`, `GG-HR`, `GG-Finance`, `GG-Sales`) plus `GG-HelpDesk`, and creates each user in their department OU. It asks you once for a temporary password, and every user must change it at first login.

Read through the script before you run it. Being able to explain what each part does is worth more than the script itself.

Also make **two users by hand in ADUC** so you know the GUI steps cold, and screenshot the "New Object - User" window.

## 3. New computers land in the right OU

By default, newly joined computers go into the plain `Computers` container, where OU-based Group Policy cannot reach them. Fix that:

```powershell
redircmp "OU=Workstations,OU=Computers,OU=LAB,DC=lab,DC=internal"
```

## 4. Domain password and lockout policy

Open **Group Policy Management**, right click **Default Domain Policy > Edit**:

`Computer Configuration > Policies > Windows Settings > Security Settings > Account Policies`

| Setting | Value |
|---|---|
| Password Policy: Minimum password length | 12 |
| Password Policy: Password must meet complexity requirements | Enabled |
| Account Lockout Policy: Account lockout threshold | 5 invalid attempts |
| Account Lockout Policy: Account lockout duration | 15 minutes |
| Account Lockout Policy: Reset account lockout counter after | 15 minutes |

Password and lockout policy for domain accounts must live in a GPO linked at the domain level. That is a classic interview question.

## 5. Group Policy Objects

Create each GPO in **Group Policy Management** (right click the OU > Create a GPO in this domain, and Link it here), then edit it.

### GPO: `USR - Screen Lock` (link to `LAB > Users`)

These are user settings, so the GPO is linked to the Users OU, not the Workstations OU:

`User Configuration > Policies > Administrative Templates > Control Panel > Personalization`

- Enable screen saver: Enabled
- Password protect the screen saver: Enabled
- Screen saver timeout: Enabled, 600 seconds

### GPO: `WS - Block USB Storage` (link to `LAB > Computers > Workstations`)

`Computer Configuration > Policies > Administrative Templates > System > Removable Storage Access`

- All Removable Storage classes: Deny all access: Enabled

### GPO: `USR - Department Drive` (link to `LAB > Users`)

`User Configuration > Preferences > Windows Settings > Drive Maps > New > Mapped Drive`

- Action: Update
- Location: `\\DC01\Departments`
- Drive letter: `S:`
- Label: `Shared`

Then a second mapped drive per department using **Item-level targeting** (Common tab > Item-level targeting > Targeting > New Item > Security Group):

| Location | Letter | Target group |
|---|---|---|
| `\\DC01\Departments\HR` | `H:` | `LAB\GG-HR` |
| `\\DC01\Departments\Finance` | `H:` | `LAB\GG-Finance` |
| `\\DC01\Departments\Sales` | `H:` | `LAB\GG-Sales` |
| `\\DC01\Departments\IT` | `H:` | `LAB\GG-IT` |

Screenshot each GPO's settings report: in Group Policy Management, click the GPO > **Settings** tab.

## 6. Department file shares

In a real company this would be on a separate file server. In this lab it lives on DC01 to save RAM. Mention that in your write-up.

```powershell
# Folders
$root = "C:\Shares\Departments"
"IT","HR","Finance","Sales" | ForEach-Object { New-Item -ItemType Directory -Force -Path "$root\$_" | Out-Null }

# Share: everyone signed in can connect, NTFS decides what they actually see
New-SmbShare -Name "Departments" -Path $root -ChangeAccess "LAB\Domain Users" -FullAccess "LAB\Domain Admins"

# Hide folders a user has no access to (Access-Based Enumeration)
Set-SmbShare -Name "Departments" -FolderEnumerationMode AccessBased -Force

# Top folder: admins full, users can only open it (this folder only, not subfolders)
icacls $root /inheritance:r /grant "LAB\Domain Admins:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "LAB\Domain Users:RX"

# Each department folder: only that department can modify
"IT","HR","Finance","Sales" | ForEach-Object {
    icacls "$root\$_" /inheritance:r /grant "LAB\Domain Admins:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "LAB\GG-$($_):(OI)(CI)M"
}
```

Plain English version of the permissions:

- **Share permissions** are the front door (can you connect at all). Kept simple on purpose.
- **NTFS permissions** are the locks on each room (what you can read or change). The most restrictive of the two always wins.
- **Access-Based Enumeration** hides rooms you cannot enter, so Sales staff do not even see the HR folder.

## 7. Delegate password resets to the help desk

This is exactly how real help desks get their permissions: not Domain Admin, just enough to do the job.

1. Add a test user (e.g. one of the IT users) to `GG-HelpDesk`.
2. In ADUC, right click `LAB > Users` > **Delegate Control...**
3. Add `GG-HelpDesk`
4. Tick **Reset user passwords and force password change at next logon**
5. Finish

Then also allow unlocking accounts: run the wizard again, choose **Create a custom task to delegate > Only the following objects > User objects > Property-specific**, and tick **Read lockoutTime** and **Write lockoutTime**.

Test later from CLIENT01 (with RSAT installed, or using `runas`) logged in as the help desk user: you can reset a password but cannot delete a user. Screenshot both.

## Done when

- [ ] OU tree built, users and groups created by script, two users made by hand
- [ ] `redircmp` set
- [ ] Password and lockout policy set in Default Domain Policy
- [ ] Three GPOs created and linked
- [ ] Departments share with NTFS permissions and ABE
- [ ] Help desk delegation tested
- [ ] Snapshot `P4-done`, screenshots, journal entry
