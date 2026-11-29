<#
.SYNOPSIS
    Quick health check for the lab domain controller (DC01).

.DESCRIPTION
    Checks the services a domain needs, DNS (internal and internet), the DHCP scope,
    disk space, locked out users, and runs dcdiag. Prints PASS / WARN / FAIL lines.
    Run on DC01 in an elevated PowerShell window.

.EXAMPLE
    .\Get-LabHealth.ps1
    .\Get-LabHealth.ps1 -OutFile C:\LabScripts\health.txt
#>
param(
    [string]$OutFile
)

$results = New-Object System.Collections.Generic.List[string]

function Write-Check {
    param([string]$Status, [string]$Message)
    $color = switch ($Status) { 'PASS' { 'Green' } 'WARN' { 'Yellow' } default { 'Red' } }
    $line = '[{0}] {1}' -f $Status, $Message
    Write-Host $line -ForegroundColor $color
    $results.Add($line)
}

Write-Host "`nLab health check on $env:COMPUTERNAME, $(Get-Date -Format 'yyyy-MM-dd HH:mm')`n" -ForegroundColor Cyan

# 1. Core services
foreach ($svc in 'NTDS','DNS','Netlogon','Kdc','W32Time','DHCPServer') {
    $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
    if (-not $s)                     { Write-Check 'WARN' "Service $svc is not installed" }
    elseif ($s.Status -eq 'Running') { Write-Check 'PASS' "Service $svc is running" }
    else                             { Write-Check 'FAIL' "Service $svc is $($s.Status)" }
}

# 2. DNS
$domainName = $null
try { $domainName = (Get-ADDomain -ErrorAction Stop).DNSRoot } catch { }
if ($domainName) {
    try {
        Resolve-DnsName -Name $domainName -Server 127.0.0.1 -ErrorAction Stop | Out-Null
        Write-Check 'PASS' "DNS resolves the domain name $domainName"
    } catch { Write-Check 'FAIL' "DNS cannot resolve $domainName" }
} else {
    Write-Check 'FAIL' 'Could not read the AD domain (is this a domain controller?)'
}
try {
    Resolve-DnsName -Name 'www.microsoft.com' -Server 127.0.0.1 -DnsOnly -ErrorAction Stop | Out-Null
    Write-Check 'PASS' 'DNS resolves internet names (forwarder works)'
} catch { Write-Check 'FAIL' 'DNS cannot resolve internet names, check the forwarder (Get-DnsServerForwarder)' }

# 3. DHCP scopes
if (Get-Command Get-DhcpServerv4ScopeStatistics -ErrorAction SilentlyContinue) {
    try {
        foreach ($scope in Get-DhcpServerv4ScopeStatistics -ErrorAction Stop) {
            $pct = [math]::Round($scope.PercentageInUse, 0)
            $msg = "DHCP scope $($scope.ScopeId): $($scope.InUse) in use, $($scope.Free) free ($pct% used)"
            if ($pct -ge 90)     { Write-Check 'FAIL' $msg }
            elseif ($pct -ge 75) { Write-Check 'WARN' $msg }
            else                 { Write-Check 'PASS' $msg }
        }
    } catch { Write-Check 'FAIL' "Could not read DHCP scopes: $($_.Exception.Message)" }
} else {
    Write-Check 'WARN' 'DHCP tools not installed on this machine'
}

# 4. Disk space
foreach ($disk in Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3') {
    $freePct = [math]::Round(($disk.FreeSpace / $disk.Size) * 100, 0)
    $freeGB  = [math]::Round($disk.FreeSpace / 1GB, 1)
    $msg = "Drive $($disk.DeviceID) has $freeGB GB free ($freePct%)"
    if ($freePct -lt 10)     { Write-Check 'FAIL' $msg }
    elseif ($freePct -lt 20) { Write-Check 'WARN' $msg }
    else                     { Write-Check 'PASS' $msg }
}

# 5. Locked out users
if (Get-Command Search-ADAccount -ErrorAction SilentlyContinue) {
    $locked = @(Search-ADAccount -LockedOut -UsersOnly)
    if ($locked.Count -eq 0) { Write-Check 'PASS' 'No locked out user accounts' }
    else { Write-Check 'WARN' "Locked out users: $(($locked.SamAccountName) -join ', ')" }
}

# 6. dcdiag (quiet mode prints only errors)
if (Get-Command dcdiag.exe -ErrorAction SilentlyContinue) {
    $diag = (dcdiag.exe /q) 2>&1 | Out-String
    if ([string]::IsNullOrWhiteSpace($diag)) { Write-Check 'PASS' 'dcdiag reported no errors' }
    else {
        Write-Check 'FAIL' 'dcdiag reported errors (details below)'
        Write-Host $diag
        $results.Add($diag)
    }
}

if ($OutFile) {
    $results | Set-Content -Path $OutFile -Encoding utf8
    Write-Host "`nSaved report to $OutFile" -ForegroundColor Cyan
}
