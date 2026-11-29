# Screenshots

One folder per phase. File names are lowercase with hyphens so they make sense on their own.

| Folder | Screenshot | Shows |
|---|---|---|
| `01-vmware/` | [vmware-version.jpg](01-vmware/vmware-version.jpg) | VMware Workstation Pro version |
| `02-pfsense/` | [pfsense-console-interfaces.jpg](02-pfsense/pfsense-console-interfaces.jpg) | pfSense console with WAN (DHCP from VMware NAT) and LAN 10.10.10.1/24 |
| `02-pfsense/` | [pfsense-dashboard.jpg](02-pfsense/pfsense-dashboard.jpg) | pfSense dashboard, reached from DC01's browser |
| `03-dc01/` | [server-manager-ad-ds-dns.jpg](03-dc01/server-manager-ad-ds-dns.jpg) | Server Manager with AD DS and DNS roles, and the `lab.internal` domain |
| `03-dc01/` | [dns-forward-reverse-zones.jpg](03-dc01/dns-forward-reverse-zones.jpg) | DNS forward zone and the `10.10.10.in-addr.arpa` reverse zone with PTR records |
| `03-dc01/` | [dhcp-scope-options.jpg](03-dc01/dhcp-scope-options.jpg) | DHCP scope options: router, DNS server, DNS domain name |
| `04-ad-gpo/` | [ou-structure-sales-users.jpg](04-ad-gpo/ou-structure-sales-users.jpg) | OU structure and the Sales users created by script |
| `04-ad-gpo/` | [gpo-department-drive.jpg](04-ad-gpo/gpo-department-drive.jpg) | GPO mapping the S: department drive |
| `04-ad-gpo/` | [gpo-screen-lock.jpg](04-ad-gpo/gpo-screen-lock.jpg) | GPO for the screen lock timeout |
| `04-ad-gpo/` | [gpo-block-usb-storage.jpg](04-ad-gpo/gpo-block-usb-storage.jpg) | GPO blocking USB storage on workstations |
| (root) | [network-diagram.png](network-diagram.png) | Network diagram |

## Before committing any screenshot, check it does not show

- Passwords, product keys, or recovery keys
- A real email address or phone number
- A Microsoft tenant admin email or tenant ID
- A home public IP address

To show a screenshot in a guide or ticket write-up:

```markdown
![DHCP scope options](../screenshots/03-dc01/dhcp-scope-options.jpg)
```
