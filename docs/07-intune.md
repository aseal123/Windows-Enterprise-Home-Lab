# Phase 7: Microsoft Intune (INTUNE01)

**Skills shown:** Microsoft Intune, Microsoft Entra ID, device enrollment, compliance and configuration policies, app deployment, Windows Update rings

Most companies now manage laptops from the cloud with Intune instead of (or as well as) Group Policy. This phase shows you can do both.

## Before you start: the tenant

Intune needs a Microsoft 365 tenant. Free options change often, so check what is available when you get here:

- **Microsoft 365 Business Premium free trial** (one month). Includes Intune Plan 1 and Entra ID P1. This is the most complete option.
- **Microsoft Intune free trial** (standalone, usually 30 days)

Things to check yourself before signing up:

- Whether it asks for a payment method. If it does, read the terms and **set a calendar reminder to cancel before the trial ends** so you are not charged.
- The trial creates a new tenant like `something.onmicrosoft.com`. Use a lab style name, not anything tied to a real company.

Because the trial is short, **do this whole phase in one or two focused sessions** and screenshot as you go. Once the trial ends, the screenshots and write-ups are your proof.

## 1. Create the VM

Same as CLIENT01 (Phase 5), but:

- Name `INTUNE01`, location `V:\VMs\INTUNE01`
- Network: **NAT**, not LAB-LAN (it only talks to Microsoft's cloud, not your domain)
- At the first setup screen, stop before signing in, and take a snapshot `oobe`. This lets you redo enrollment as many times as you want.

## 2. Tenant setup

In the **Microsoft 365 admin center** (admin.microsoft.com):

1. Create two test users, e.g. `Alex Tester` and `Sam Pilot`, and assign each a Business Premium (or Intune) license
2. Create a security group `Intune-Pilot` and add both users

In the **Intune admin center** (intune.microsoft.com):

3. **Devices > Enrollment > Windows > Automatic Enrollment**: set **MDM user scope** to **Some** and pick `Intune-Pilot` (or All)

Screenshot the automatic enrollment setting.

## 3. Enroll the device

Revert INTUNE01 to the `oobe` snapshot and power on. At setup:

- Choose **Set up for work or school**
- Sign in as `Alex Tester`

This **joins the device to Microsoft Entra ID and enrolls it in Intune automatically** in one step.

(If Windows is already set up: **Settings > Accounts > Access work or school > Connect > Join this device to Microsoft Entra ID**.)

In the Intune admin center: **Devices > Windows**. INTUNE01 should appear within a few minutes. Screenshot the device's overview page.

## 4. Compliance policy

**Devices > Compliance > Create policy > Windows 10 and later**

- Name: `WIN - Baseline Compliance`
- System Security: Require a password to unlock: Require
- System Security: Firewall: Require
- System Security: Microsoft Defender Antimalware: Require
- Device Properties: Minimum OS version: pick a recent Windows 11 build number
- Actions for noncompliance: Mark device noncompliant immediately
- Assign to `Intune-Pilot`

On INTUNE01: **Settings > Accounts > Access work or school > click the account > Info > Sync**. Check the device's compliance status in Intune. Screenshot it.

## 5. Configuration profile

**Devices > Configuration > Create > New policy > Windows 10 and later > Settings catalog**

- Name: `WIN - Device Restrictions`
- Add settings (use the search box):
  - **Camera > Allow Camera**: Not allowed
  - **Device Lock > Max Inactivity Time Device Lock**: 10 minutes
  - **Experience > Allow Cortana**: Block (or any other setting you want to show)
- Assign to `Intune-Pilot`

Sync INTUNE01 and confirm the settings arrived. In Intune: open the profile > **Device status**. Screenshot.

Compare in your write-up: this is the cloud version of what you did with GPOs in Phase 4.

## 6. Windows Update ring

**Devices > Windows updates > Update rings > Create profile**

- Name `Ring - Pilot`
- Quality update deferral: 0 days, Feature update deferral: 30 days
- Assign to `Intune-Pilot`

## 7. Deploy an app

**Apps > Windows > Add > Microsoft Store app (new)**

- Search for **Company Portal**, add it, assign as **Required** to `Intune-Pilot`

Optionally also add **Microsoft 365 Apps** (Apps > Windows > Add > Microsoft 365 Apps). Watch them install on INTUNE01 after a sync. Screenshot the app install status.

## 8. Break and fix (feeds the troubleshooting guide)

1. On INTUNE01, turn off the firewall: `Set-NetFirewallProfile -All -Enabled False` (as admin)
2. Sync, wait, and watch the device go **Not compliant** in Intune
3. Turn it back on, sync, and watch it go compliant again
4. Write it up as ticket T12 (see [08-troubleshooting-scenarios.md](08-troubleshooting-scenarios.md))

## 9. Remote actions

From the device page in Intune try **Sync** and **Restart**. At the very end of the phase, try **Wipe** (revert to the `oobe` snapshot afterwards). Screenshot the action status.

## Stretch goal: Windows Autopilot

Autopilot is how companies ship a laptop straight to a new hire who signs in and gets everything set up automatically.

1. On INTUNE01 (as admin):
   ```powershell
   Install-Script -Name Get-WindowsAutopilotInfo -Force
   Get-WindowsAutopilotInfo -OutputFile C:\autopilot.csv
   ```
2. Intune: **Devices > Enrollment > Windows > Devices (Windows Autopilot) > Import** the CSV
3. Create a deployment profile and assign it
4. Revert INTUNE01 to `oobe` (or Wipe it) and watch the Autopilot sign-in screen with your tenant's branding

Do not commit `autopilot.csv`. It contains the device's hardware hash.

## Done when

- [ ] Tenant created, two licensed users, `Intune-Pilot` group
- [ ] INTUNE01 Entra joined and showing in Intune
- [ ] Compliance policy, configuration profile, update ring, and one app deployed and verified
- [ ] Noncompliance break/fix done and written up
- [ ] Calendar reminder set to cancel the trial
- [ ] Screenshots, journal entry
