# Lab 5.1.5: Tracing a Route

**Verifying connectivity with `ping`, tracing paths with `traceroute`, and comparing a terminal trace with a web-based trace.**

Part of my hands-on cybersecurity learning, completed in the Cisco CyberOps Workstation VM.

---

## Objectives

| Part | Goal |
|------|------|
| 1 | Verify network connectivity using `ping` |
| 2 | Trace a route to a remote server using `traceroute` and save the output to a file |
| 3 | Trace a route to a remote server using a web-based traceroute tool |

## Environment and tools

- **Lab VM:** CyberOps Workstation (Linux, terminal)
- **Commands:** `ping`, `traceroute`, `cat`, output redirection (`>`), `systemctl`
- **Web tool:** [gsuite.tools/traceroute](https://gsuite.tools/traceroute), opened in Firefox
- **Targets:** `www.cisco.com` (Akamai CDN), `www.afrinic.net` (African Regional Internet Registry)

---

## Part 1: Verifying connectivity with ping

### Issues I encountered

Before connectivity worked cleanly, I hit three problems. I documented each one with what I saw and what it means.

#### 1. DHCP client service not found

```
[analyst@secOps ~]$ sudo systemctl start dhcpcd
Failed to start dhcpcd.service: Unit dhcpcd.service not found.
```

![DHCP error](screenshots/01-dhcp-error.png)

- **What it means:** The `dhcpcd` service does not exist as a systemd unit on this VM, so I could not start a DHCP client with that name.
- **What I would check next:** `ip addr` (is the interface up and does it have an address?), `ip route` (is there a default gateway?), and `systemctl list-units | grep -i dhcp` (which network service is actually in use?).

#### 2. DNS name resolution failure

```
[analyst@secOps ~]$ ping google.com
ping: google.com: Temporary failure in name resolution
```

![DNS error](screenshots/02-dns-resolution-error.png)

- **What it means:** The host could not turn the name `google.com` into an IP address. This is a **DNS (name resolution)** problem, not necessarily a connectivity problem.
- **Key lesson:** Test by IP address as well as by name. If an IP works and a name does not, DNS is the likely fault.
- **What I would check next:** `cat /etc/resolv.conf` (is a DNS server configured?) and `nslookup` or `dig` against a known server.

#### 3. Abnormal ping replies from 8.8.8.8

```
[analyst@secOps ~]$ ping 8.8.8.8
ping: Warning: time of day goes back (-3624251359445361213us), taking countermeasures
64 bytes from 8.8.8.8: icmp_seq=0 ttl=64 time=0.000 ms
wrong data byte #16 should be 0x10 but was 0x8
64 bytes from 8.8.8.8: icmp_seq=0 ttl=64 time=0.000 ms (DUP!)
...
```

![Ping error](screenshots/03-ping-error-8.8.8.8.png)

I noticed several things that did not look like a healthy internet path:

- **`time of day goes back`:** the system clock jumped backwards, which points to a clock problem in the VM.
- **`time=0.000 ms`:** a real round trip to a public server cannot take 0 ms.
- **`(DUP!)`:** the same sequence number (`icmp_seq=0`) was answered many times.
- **`wrong data byte #16 should be 0x10 but was 0x8`:** the reply payload did not match what was sent.

Together these suggest the replies were not genuine replies from 8.8.8.8, and that the VM clock or virtual network adapter was misbehaving. The lab itself notes that a wrong VM clock causes problems, and that the VM adapter may need to be set to **Bridged Adapter**. I treated this as a lab-environment fault, not as a real result for 8.8.8.8.

### Successful connectivity test

```
[analyst@secOps ~]$ ping www.cisco.com
PING e2867.dsca.akamaiedge.net (2.17.153.67) 56(84) bytes of data.
64 bytes from 2.17.153.67: icmp_seq=1 ttl=64 time=123 ms
...
--- e2867.dsca.akamaiedge.net ping statistics ---
42 packets transmitted, 42 received, 0% packet loss, time 54440ms
rtt min/avg/max/mdev = 102.931/122.409/154.024/10.255 ms
```

![Ping Cisco](screenshots/04-ping-cisco-success.png)

| Measurement | Result |
|-------------|--------|
| Name resolved to | `e2867.dsca.akamaiedge.net` (2.17.153.67) |
| Packets sent / received | 42 / 42 |
| Packet loss | **0%** |
| Round-trip time (min / avg / max) | 102.9 / **122.4** / 154.0 ms |

**What I learned:**
- `www.cisco.com` is served from Akamai, a **content delivery network (CDN)**. The name points to the CDN, and the IP address depends on where you ask from.
- DNS resolution worked here, and with 0% loss the destination was reachable.
- The `ttl=64` on every reply is different from the lab's sample output (ttl=59). I did not investigate why, but it is worth noting for later.

---

## Part 2: Tracing a route with traceroute

### Trace to www.cisco.com

```
[analyst@secOps ~]$ traceroute www.cisco.com
traceroute to e2867.dsca.akamaiedge.net (2.17.153.67), 64 hops max
```

![Traceroute to Cisco](screenshots/07-traceroute-cisco-terminal.png)

| Hop | IP address | Average latency | Notes |
|-----|-----------|-----------------|-------|
| 1 | 10.110.85.165 | 3.7 ms | Private address, first router (my local gateway) |
| 2 | no reply | | Did not answer probes |
| 3 | 10.188.67.193 | 91.7 ms | Private address, big jump in latency |
| 4, 5 | no reply | | |
| 6 | 10.206.225.18 | 114.5 ms | Private address |
| 7 | no reply | | |
| 8 | 196.201.62.223 | 83.2 ms | First public address |
| 9 | 105.177.11.74 | 135.7 ms | |
| 10 | 62.115.202.208 | 133.5 ms | Same 62.115.x.x range as a transit carrier seen in Part 3 |
| 11 | 62.115.136.181 | 187.3 ms | |
| 12 | 62.115.137.209 | 230.5 ms | |
| 13 | 62.115.167.115 | 210.7 ms | |
| 14 | 23.210.58.197 | 196.3 ms | Responding hop closest to the destination |
| 15 to 21 | no reply | | I stopped the trace with `Ctrl+C` at hop 21 |

**Observations:**
- **The first hops use private addresses** (10.x.x.x). That is normal, because they are routers inside my network and my provider's network, which are not reachable from the internet.
- **Latency rises along the path** from about 4 ms to about 190 to 230 ms. Hop 3 jumps to about 92 ms, which suggests that is where my local access network hands traffic on to the wider network.
- **Some hops show `* * *`.** Many routers are set not to answer traceroute probes, or firewalls block them. A missing reply does not mean that the path is broken.
- **Traceroute never listed the final server, yet ping to the same host worked.** This shows that a trace can look incomplete even though the destination is reachable.
- **Per-hop times are not reliable for judging the full path.** Hops 11 to 13 look slower (around 190 to 230 ms) than the final ping average (122 ms), because routers often answer probes to themselves at low priority.

### Saving the output and tracing an RIR website

I traced the African Regional Internet Registry (AFRINIC) and saved the output to a file with `>`.

```
[analyst@secOps ~]$ traceroute www.afrinic.com > afrinic_route
traceroute: unknown host
[analyst@secOps ~]$ traceroute www.afrinic.net > afrinic_route
^C
[analyst@secOps ~]$ cat afrinic_route
traceroute to www.afrinic.net (196.192.112.151), 64 hops max
```

![Saved traceroute output](screenshots/05-traceroute-saved-output-afrinic.png)

**Two things I learned from this:**
1. **My first command used the wrong domain** (`.com` instead of `.net`), so traceroute reported `unknown host`. A typo in a hostname is a quick thing to rule out when a name will not resolve.
2. **The redirect `>` creates (and overwrites) the file** before the command finishes. I interrupted the second trace with `Ctrl+C`, and `cat` still showed the partial output that had been saved.

| Hop | IP address | Average latency | Notes |
|-----|-----------|-----------------|-------|
| 1 | 10.110.85.165 | 4.6 ms | Same local gateway as the Cisco trace |
| 3 | 10.188.67.193 | 149.0 ms | Same private hop as before |
| 6 | 10.206.225.18 | 39.7 ms | |
| 8 | 196.201.62.223 | 94.3 ms | Same public hop as the Cisco trace |
| 9 | 196.201.61.224 | 91.3 ms | |
| 10 | 196.60.12.16 | 120.0 ms | One reply out of three |
| 11 | 102.130.70.200 | 194.4 ms | |
| 12 | 100.64.192.149 | 232.8 ms | `100.64.x.x` is shared address space used inside provider networks (carrier-grade NAT) |
| 13 | 102.130.69.5 | 295.0 ms | |
| 14 | 102.130.68.113 | 413.4 ms | Highest latency in the trace |
| 15, 16 | no reply | | Output cut when I stopped the trace |

**Observations:**
- The first eight hops are identical to the Cisco trace, so both destinations leave my network by the same route and only split further out.
- Latency is not always rising. Hop 6 (about 40 ms) is lower than hop 3 (about 149 ms). This happens because routers treat probe replies as low priority, and it shows why one trace should be read as a rough guide.
- Hop 12 uses `100.64.192.149`, an address from the range reserved for carrier-grade NAT. That suggests the provider's network uses NAT inside its own infrastructure.

---

## Part 3: Web-based traceroute

I traced `www.cisco.com` from [gsuite.tools/traceroute](https://gsuite.tools/traceroute).

![Web traceroute](screenshots/06-web-traceroute-gsuite-cisco.png)

```
traceroute to www.cisco.com (23.45.136.94), 30 hops max, 60 byte packets
```

| Hop | Host | IP | Time |
|-----|------|----|------|
| 1 | `_gateway` | 209.151.144.1 | 0.059 ms |
| 2 | 100.70.173.105 | 100.70.173.105 | 0.183 ms |
| 3 | 172.23.255.101 | 172.23.255.101 | 0.176 ms |
| 4 | 172.23.255.238 | 172.23.255.238 | 0.172 ms |
| 5 | `multi-use.cogentco.com` | 38.104.135.225 | 0.529 ms |
| 6 | `palo-bb4-link.ip.twelve99.net` | 62.115.141.120 | 3.352 ms |
| 7 | `be6009.ccr41.sjc03.atlas.cogentco.com` | 154.54.169.38 | 0.990 ms |
| 8 | no reply | | |
| 9 | `ae5.r02.border.sjc02.sdn.netarch.akamai.com` | 23.203.158.61 | 48.519 ms |
| 10 to 22 | no reply | | |

### Question: Review the geographical locations of the responding hops. What did you observe regarding the path?

The hostnames tell the story, because the visible part of the map only shows the south-western United States and northern Mexico. The router names contain **`palo`** (Palo Alto) and **`sjc`** (San Jose), so the path stays on the **west coast of the United States, in California**. Traffic passes through two large transit carriers (**Cogent** and **Twelve99**) and then reaches **Akamai's border router in San Jose**. The path is short and stays within one region. The latency stays below 4 ms until the Akamai border router (48.5 ms). Hop 8 and every hop after hop 9 did not respond, so the last part of the route into Akamai's network is hidden, probably because of filtering.

### Reflection question: How is the traceroute different when going to www.cisco.com from the terminal (Part 2) rather than the online website?

| | Terminal trace (Part 2) | Web trace (Part 3) |
|---|---|---|
| **Starting point** | My VM, through my own network and internet provider | The web tool's server, in the United States (judging by the hop names) |
| **First hops** | Private 10.x.x.x addresses, 3 to 4 ms at hop 1, then about 90 ms at hop 3 | Sub-millisecond hops inside a data centre |
| **Latency** | Rises to about 190 to 230 ms | Stays under 4 ms until hop 9 (48.5 ms) |
| **Destination IP** | 2.17.153.67 | 23.45.136.94 |
| **Hostnames** | Numeric IP addresses only | Hostnames for most hops, which reveal carriers and locations |
| **Presentation** | Plain text, up to 64 hops | Table and map, up to 30 hops |

**Why the results differ:**
1. **The starting point is different.** A traceroute shows the path from where it is run. The terminal trace shows the route out of my network, and the web trace shows the route out of the tool's server in the US.
2. **The CDN gives a different server to each requester.** Cisco's site is served by Akamai, so the name resolved to two different IP addresses (2.17.153.67 and 23.45.136.94), each close to the person asking.
3. **Hostnames make the web trace easier to read.** Names like `sjc03` and `twelve99` reveal the carrier and the city, which the numeric output of my terminal did not.
4. **Both traces have silent hops.** Both contain `*` rows, and the Cisco traces end in a long run of them, so neither shows a clean route all the way to the destination.

---

## Key takeaways

- `ping` checks reachability and round-trip time. `traceroute` shows the path and where delay builds up. Use them together.
- When a connection fails, work through the layers: **interface and IP address, gateway, DHCP, DNS, then the remote host**. Testing by IP and by name separates DNS faults from connectivity faults.
- Traceroute results depend on the **vantage point**, the **CDN**, and routers that **do not answer probes**. A `* * *` hop is not necessarily a fault.
- Private (`10.x`), shared (`100.64.x`) and public addresses on a path give clues about NAT and provider networks.
- Saving output with `>` is a quick way to keep evidence for a report or an escalation.

## Commands used

```bash
ping www.cisco.com
ping 8.8.8.8
traceroute www.cisco.com
traceroute www.afrinic.net > afrinic_route
cat afrinic_route
sudo systemctl start dhcpcd
```

## Repository structure

```
lab-5.1.5-tracing-a-route/
├── README.md
└── screenshots/
    ├── 01-dhcp-error.png
    ├── 02-dns-resolution-error.png
    ├── 03-ping-error-8.8.8.8.png
    ├── 04-ping-cisco-success.png
    ├── 05-traceroute-saved-output-afrinic.png
    ├── 06-web-traceroute-gsuite-cisco.png
    └── 07-traceroute-cisco-terminal.png
```

*Lab from the Cisco CyberOps Associate curriculum. All results come from my own lab session, and results will differ by location and provider.*
