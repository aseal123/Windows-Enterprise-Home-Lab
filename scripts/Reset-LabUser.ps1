#Requires -Modules ActiveDirectory
<#
.SYNOPSIS
    Help desk helper: shows a user's account status, unlocks it, and optionally resets the password.

.DESCRIPTION
    The everyday "I'm locked out / I forgot my password" ticket in one script.
    Works for a Domain Admin or for a member of GG-HelpDesk with delegated rights.
    Always verify the caller's identity before resetting a password.

.EXAMPLE
    .\Reset-LabUser.ps1 -Username jsmith
    .\Reset-LabUser.ps1 -Username jsmith -ResetPassword
#>
param(
    [Parameter(Mandatory)]
    [string]$Username,

    [switch]$ResetPassword
)

$ErrorActionPreference = 'Stop'

$props = 'DisplayName','Enabled','LockedOut','BadLogonCount','LastBadPasswordAttempt',
         'PasswordLastSet','PasswordExpired','LastLogonDate','Department'
$user = Get-ADUser -Identity $Username -Properties $props

Write-Host "`nAccount status for $($user.DisplayName) ($Username)" -ForegroundColor Cyan
$user | Select-Object DisplayName, Department, Enabled, LockedOut, BadLogonCount,
    LastBadPasswordAttempt, PasswordLastSet, PasswordExpired, LastLogonDate | Format-List

if (-not $user.Enabled) {
    Write-Warning "This account is DISABLED. Check whether it was disabled on purpose (offboarding) before enabling it."
}

if ($user.LockedOut) {
    Unlock-ADAccount -Identity $Username
    Write-Host "Account unlocked." -ForegroundColor Green
} else {
    Write-Host "Account is not locked." -ForegroundColor DarkGray
}

if ($ResetPassword) {
    $newPassword = Read-Host -AsSecureString "New temporary password for $Username"
    Set-ADAccountPassword -Identity $Username -Reset -NewPassword $newPassword
    Set-ADUser -Identity $Username -ChangePasswordAtLogon $true
    Write-Host "Password reset. User must change it at next login." -ForegroundColor Green
}

Write-Host "`nRemember to log what you did in the ticket." -ForegroundColor Yellow
