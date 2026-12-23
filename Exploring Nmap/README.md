# Exploring Nmap

A hands-on write-up of Cisco Networking Academy CyberOps lab 9.3.8. I use the Nmap manual page to learn the tool, then scan my own lab VM, my lab network, and a remote test server, and document what I find.

## What this project covers

- **Part 1:** reading the `nmap` man page, finding the example scan, and explaining the `-A` and `-T4` switches.
- **Part 2:** scanning for open ports on `localhost`, on the local network (`10.0.2.0/24`), and on the remote test server `scanme.nmap.org`.

I only scanned systems I own or that are provided for testing. Scanning a network without permission from its owner is not acceptable.

## Environment

- NetAcad CyberOps Workstation VM in VirtualBox (user `analyst`)
- Nmap 7.80
- Lab network 10.0.2.0/24, VM address 10.0.2.15

## Contents

| File | Description |
|---|---|
| `report.md` | The full write-up (commands, evidence, analysis) |
| `report.pdf` | Black-and-white PDF of the report, built from `report.md` |
| `screenshots/` | Numbered screenshots, one per step |
| `style.css`, `build_pdf.sh` | Used to build the PDF |

## Progress

- [x] Part 1: man page, example scan, `-A` and `-T4`
- [x] Step 1: scan of localhost
- [x] Step 2: scan of the local network
- [x] Step 3, first attempt: typo in the hostname (`.com` instead of `.org`), documented as troubleshooting
- [ ] Step 3: scan of `scanme.nmap.org` and the browser check of the site
- [ ] Final conclusion update

## Rebuilding the PDF

```bash
./build_pdf.sh
```

Requires `pandoc` and `wkhtmltopdf`.
