#Requires -Modules ActiveDirectory
<#
.SYNOPSIS
    Builds the lab's OU structure, department security groups, and user accounts from users.csv.

.DESCRIPTION
    Run on DC01 as a Domain Admin. Safe to run more than once: anything that already exists is skipped.

    Creates:
      OU=LAB
        OU=Users  (with one OU per department found in the CSV)
        OU=Computers (Workstations, Servers)
        OU=Groups
        OU=Service Accounts
        OU=Disabled Users
      A global security group per department named GG-<Department>, plus GG-HelpDesk
      One user per CSV row, username = first initial + last name (e.g. jsmith)

    Every user gets the same temporary password (asked for once, never stored)
    and must change it at first login.

.EXAMPLE
    .\New-LabUsers.ps1
    .\New-LabUsers.ps1 -CsvPath C:\LabScripts\users.csv
#>
param(
    [string]$CsvPath = (Join-Path $PSScriptRoot 'users.csv'),
    [string]$TopOU   = 'LAB'
)

$ErrorActionPreference = 'Stop'

$domain   = Get-ADDomain
$domainDN = $domain.DistinguishedName
$dnsRoot  = $domain.DNSRoot

function New-LabOU {
    param([string]$Name, [string]$Path)
    $dn = "OU=$Name,$Path"
    if (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue) {
        Write-Host "  OU exists:      $dn" -ForegroundColor DarkGray
    } else {
        New-ADOrganizationalUnit -Name $Name -Path $Path -ProtectedFromAccidentalDeletion $true
        Write-Host "  OU created:     $dn" -ForegroundColor Green
    }
    return $dn
}

function New-LabGroup {
    param([string]$Name, [string]$Path, [string]$Description)
    if (Get-ADGroup -Filter "SamAccountName -eq '$Name'" -ErrorAction SilentlyContinue) {
        Write-Host "  Group exists:   $Name" -ForegroundColor DarkGray
    } else {
        New-ADGroup -Name $Name -SamAccountName $Name -GroupScope Global -GroupCategory Security `
            -Path $Path -Description $Description
        Write-Host "  Group created:  $Name" -ForegroundColor Green
    }
}

if (-not (Test-Path $CsvPath)) { throw "CSV not found: $CsvPath" }
$users = Import-Csv $CsvPath
$departments = $users.Department | Sort-Object -Unique

Write-Host "`nBuilding OU structure in $dnsRoot" -ForegroundColor Cyan
$topDN       = New-LabOU -Name $TopOU -Path $domainDN
$usersDN     = New-LabOU -Name 'Users' -Path $topDN
$computersDN = New-LabOU -Name 'Computers' -Path $topDN
$null        = New-LabOU -Name 'Workstations' -Path $computersDN
$null        = New-LabOU -Name 'Servers' -Path $computersDN
$groupsDN    = New-LabOU -Name 'Groups' -Path $topDN
$null        = New-LabOU -Name 'Service Accounts' -Path $topDN
$null        = New-LabOU -Name 'Disabled Users' -Path $topDN
foreach ($dept in $departments) { $null = New-LabOU -Name $dept -Path $usersDN }

Write-Host "`nCreating security groups" -ForegroundColor Cyan
foreach ($dept in $departments) {
    New-LabGroup -Name "GG-$dept" -Path $groupsDN -Description "All $dept department staff"
}
New-LabGroup -Name 'GG-HelpDesk' -Path $groupsDN -Description 'Help desk staff: delegated password reset and unlock'

Write-Host "`nCreating users" -ForegroundColor Cyan
$tempPassword = Read-Host -AsSecureString 'Temporary password for all new users (must meet the domain password policy)'

foreach ($u in $users) {
    $first = $u.FirstName.Trim()
    $last  = $u.LastName.Trim()
    $dept  = $u.Department.Trim()
    $sam   = ($first.Substring(0,1) + $last).ToLower() -replace '[^a-z0-9]', ''

    if (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue) {
        Write-Host "  User exists:    $sam" -ForegroundColor DarkGray
    } else {
        New-ADUser -Name "$first $last" `
            -GivenName $first -Surname $last -DisplayName "$first $last" `
            -SamAccountName $sam -UserPrincipalName "$sam@$dnsRoot" `
            -Department $dept -Title $u.Title -Company 'LAB' `
            -Path "OU=$dept,$usersDN" `
            -AccountPassword $tempPassword -Enabled $true -ChangePasswordAtLogon $true
        Write-Host "  User created:   $sam ($first $last, $dept)" -ForegroundColor Green
    }

    $group = "GG-$dept"
    $isMember = Get-ADGroupMember -Identity $group | Where-Object SamAccountName -eq $sam
    if (-not $isMember) {
        Add-ADGroupMember -Identity $group -Members $sam
        Write-Host "  Added $sam to $group" -ForegroundColor Green
    }
}

Write-Host "`nDone. $($users.Count) users processed across $($departments.Count) departments." -ForegroundColor Cyan
