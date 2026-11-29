<#
.SYNOPSIS
    Builds guide.html (the clickable, step by step version of this guide) from the Markdown files.

.DESCRIPTION
    Reads README.md, every guide in docs/, and the ticket template, puts them into
    assets/guide.template.html, and writes guide.html at the repo root.
    Run it again any time a guide changes. Open guide.html in Chrome to follow along.
    Checklist ticks are saved in the browser, so they survive rebuilds.

.EXAMPLE
    .\scripts\Build-Guide.ps1
    .\scripts\Build-Guide.ps1 -Open
#>
param([switch]$Open)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

$plan = @(
    @{ file = 'README.md';                                   id = 'README'; nav = 'Project overview';           group = 'Start here'; badge = '*' }
    @{ file = 'docs/00-plan-and-hardware.md';               nav = 'Plan, hardware, downloads';  group = 'Start here'; badge = '0' }
    @{ file = 'docs/01-vmware-and-networks.md';             nav = 'VMware and lab networks';    group = 'Build the lab'; badge = '1' }
    @{ file = 'docs/02-pfsense-firewall.md';                nav = 'pfSense firewall';           group = 'Build the lab'; badge = '2' }
    @{ file = 'docs/03-domain-controller-dns-dhcp.md';      nav = 'Domain controller, DNS, DHCP'; group = 'Build the lab'; badge = '3' }
    @{ file = 'docs/04-users-groups-gpo-fileshares.md';     nav = 'Users, groups, GPO, shares'; group = 'Build the lab'; badge = '4' }
    @{ file = 'docs/05-windows-11-clients.md';              nav = 'Windows 11 client';          group = 'Build the lab'; badge = '5' }
    @{ file = 'docs/06-ticketing-jira.md';                  nav = 'Ticketing (Jira)';           group = 'Build the lab'; badge = '6' }
    @{ file = 'docs/07-intune.md';                          nav = 'Microsoft Intune';           group = 'Build the lab'; badge = '7' }
    @{ file = 'docs/08-troubleshooting-scenarios.md';       nav = 'Break/fix tickets';          group = 'Practise and prove it'; badge = '8' }
    @{ file = 'docs/09-security-wazuh-laps-hardening.md';   nav = 'Security: Wazuh, LAPS';      group = 'Practise and prove it'; badge = '9' }
    @{ file = 'docs/lab-journal.md';                        nav = 'Lab journal';                group = 'Document it'; badge = 'J' }
    @{ file = 'templates/ticket-writeup.md';                id = 'ticket-writeup'; nav = 'Ticket write-up template'; group = 'Document it'; badge = 'T' }
)

$sections = foreach ($p in $plan) {
    $path = Join-Path $root $p.file
    if (-not (Test-Path $path)) { Write-Warning "Missing $($p.file), skipped"; continue }
    $md = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)

    # The README's progress list duplicates each phase's own checklist, so show it as plain links
    if ($p.file -eq 'README.md') { $md = $md -replace '(?m)^- \[[ xX]\] ', '- ' }

    $id = if ($p.id) { $p.id } else { [IO.Path]::GetFileNameWithoutExtension($p.file) }
    [pscustomobject]@{ id = $id; navTitle = $p.nav; group = $p.group; badge = $p.badge; md = $md }
}

# ConvertTo-Json escapes < and > as < / >, so the data cannot break out of its <script> tag
$json = ConvertTo-Json -InputObject @($sections) -Depth 3 -Compress

$template = [IO.File]::ReadAllText((Join-Path $root 'assets/guide.template.html'), [Text.Encoding]::UTF8)
$html = $template.Replace('__GUIDE_DATA__', $json)

$out = Join-Path $root 'guide.html'
[IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding($false)))
Write-Host "Built $out with $(@($sections).Count) sections." -ForegroundColor Green

if ($Open) {
    $chrome = @(
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($chrome) { Start-Process $chrome -ArgumentList "`"$out`"" } else { Start-Process $out }
}
