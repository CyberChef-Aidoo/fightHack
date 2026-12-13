# Using Wireshark to Examine Ethernet Frames

A hands-on write-up of Cisco Networking Academy CyberOps lab 8.2.8. I work through the lab on the CyberOps Workstation VM, capture traffic in Wireshark, and document what I observe in my own words.

## What this project covers

- **Part 1:** the Ethernet II frame header fields (preamble, destination, source, type, data, FCS) and how they appear in a Wireshark capture of ARP and ICMP traffic.
- **Part 2:** a live capture from host H3 in a Mininet topology. I ping the default gateway and then a remote server, and compare the frames to see which addresses change and which stay the same.

## Environment

- NetAcad CSE Lab VM (CyberOps Workstation, build 2023-02-10)
- Mininet topology: R1, S1, hosts H1, H2, H3 and H4
- Wireshark

## Contents

| File | Description |
|---|---|
| `report.md` | The full write-up (steps, evidence, analysis) |
| `report.pdf` | Black-and-white PDF of the report, built from `report.md` |
| `screenshots/` | Numbered screenshots, one per step |
| `style.css`, `build_pdf.sh` | Used to build the PDF |

## Progress

- [x] Topology started and H3 terminal opened
- [x] H3 network configuration (IP, MAC, default gateway)
- [x] ARP cache checked, Wireshark capture started
- [x] Ping to the default gateway, ICMP filter applied
- [x] Echo request and reply frames examined
- [x] Ping to the remote server (172.16.0.40) and comparison
- [ ] Part 1 header-field analysis
- [x] Analysis, reflection and conclusion

## Rebuilding the PDF

```bash
./build_pdf.sh
```

Requires `pandoc` and `wkhtmltopdf`.
