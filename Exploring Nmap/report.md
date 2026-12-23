---
title: "Exploring Nmap"
subtitle: "Lab 9.3.8, Cisco Networking Academy CyberOps"
author: "Emmanuel Aidoo"
date: "16 December 2026"
---

# 1. Objective

I want to learn what Nmap does and how to read its output. In Part 1 I use the manual page to understand the tool and the options in its example scan. In Part 2 I scan three targets, my own VM, my local network, and a remote test server, and record which ports and services are open.

# 2. Environment

| Item | Detail |
|---|---|
| Virtual machine | NetAcad CyberOps Workstation VM in VirtualBox |
| User | analyst |
| Nmap version | 7.80 |
| VM address | 10.0.2.15 (network 10.0.2.0/24) |
| Internet access | Yes, needed for the remote scan |

I only scanned systems I own or that are provided for testing. Nmap should never be pointed at a network without permission from the owner.

# 3. Part 1: Exploring Nmap

## The manual page

I opened the manual page with:

```
man nmap
```

The page header reads "Nmap Reference Guide". It gives the name as "Network exploration tool and security / port scanner" and the synopsis as `nmap [Scan Type...] [Options] {target specification}`. The description explains that Nmap sends raw IP packets to work out which hosts are on a network, which services they offer, which operating systems they run, and what kind of firewalls are in place.

![Figure 1: The top of the nmap man page](screenshots/01-man-nmap-synopsis.png)

## Finding the example scan

Inside the man page I searched forward for the word "example" by typing `/example` and pressing Enter, then used `n` to jump to the next match and `q` to quit. The search highlights every match and landed me on Example 1, "A representative Nmap scan".

![Figure 2: Searching the man page for "example"](screenshots/02-man-nmap-example-search.png)

The command in Example 1 is:

```
nmap -A -T4 scanme.nmap.org
```

| Switch | What it does |
|---|---|
| `-A` | Turns on OS detection, version detection, script scanning and traceroute |
| `-T4` | Selects timing template 4, which makes the scan faster. It is meant for a reasonably fast and reliable connection such as broadband or Ethernet |

One small thing I noticed: the options summary inside the man page says Nmap 7.70SVN, while the installed program reports 7.80. The manual is slightly older than the binary.

# 4. Part 2: Scanning for open ports

## Step 1: Scan localhost

```
nmap -A -T4 localhost
```

![Figure 3: Scan of localhost](screenshots/03-scan-localhost.png)

Nmap reported the host as up with a latency of 0.00027 seconds, 997 closed ports, and three open ports:

| Port | State | Service | Software |
|---|---|---|---|
| 21/tcp | open | ftp | vsftpd (the status output reports vsFTPd 3.0.5) |
| 22/tcp | open | ssh | OpenSSH 8.9p1 Ubuntu 3ubuntu0.1 (protocol 2.0) |
| 23/tcp | open | telnet | Linux telnetd |

The FTP script output shows that anonymous FTP login is allowed (FTP code 230). It also states that the control and data connections are plain text. The scan finished in 19.99 seconds and reported the OS as Linux.

## Step 2: Scan my local network

My VM's address is 10.0.2.15, so the network address is 10.0.2.0 and the prefix is /24, which is shorthand for the netmask 255.255.255.0. I scanned every address in that range:

```
nmap -A -T4 10.0.2.0/24
```

![Figure 4: Scan of the 10.0.2.0/24 network](screenshots/04-scan-local-network.png)

Nmap scanned 256 addresses in 21.66 seconds and found one host up: my own VM, reported as labvm (10.0.2.15), with a latency of 0.00014 seconds. It showed the same three open ports as the localhost scan: FTP (21), SSH (22) and Telnet (23).

No other host answered. I think this is because my VM sits behind VirtualBox's NAT, which keeps it on a small private network with no other machines for Nmap to find, but I have not tested that.

### Comparing the two scans

| | Localhost scan | Network scan |
|---|---|---|
| Target | 127.0.0.1 | 10.0.2.0/24 (256 addresses) |
| Hosts up | 1 | 1 (labvm, 10.0.2.15) |
| Open ports | 21, 22, 23 | 21, 22, 23 |
| FTP "Connected to" address | 127.0.0.1 | 10.0.2.15 |
| Time | 19.99 s | 21.66 s |

The services are the same. The only visible difference is the address the FTP server sees the connection from, which shows that the first scan reached the VM through the loopback interface and the second through its network address.

## Step 3: Scan a remote server

### First attempt: a typo in the hostname

I typed the hostname with the wrong top-level domain:

```
nmap -A -T4 scanme.nmap.com
```

Nmap answered with "Host seems down" and "0 hosts up" after about two seconds. I ran it again with a capital S in the name and got the same result.

![Figure 5: Scan of scanme.nmap.com reporting the host as down](screenshots/05-scanme-nmap-com-host-down.png)

The problem was the hostname. The test server provided for this exercise is `scanme.nmap.org`, which is the name used in the man page example and in the lab instructions. I typed `.com`. The name did resolve to an address (Nmap scanned one IP), so DNS and my internet connection were working, but that address was not the test server and did not respond. Capital letters make no difference in a hostname, so the second try changed nothing. The suggestion to use `-Pn` would not have fixed this either, because the host was not blocking pings, it was simply the wrong host.

### Corrected scan

*Pending: scan of `scanme.nmap.org`, plus the browser visit to read the site's message.*

# 5. Analysis

Both scans of my own VM show services I would not want exposed on a real system:

- **Anonymous FTP is enabled.** Anyone can log in as the `ftp` user without credentials.
- **FTP and Telnet send everything in plain text.** The scan output says so for FTP, and Telnet works the same way. Usernames, passwords and data can be read by anyone who captures the traffic. SSH is the encrypted replacement for Telnet.
- **Version detection hands over useful detail.** Nmap told me the exact FTP and SSH software and versions. An attacker can use that to look for known weaknesses in those versions.
- **Only 3 of the 1,000 default ports are open.** Nmap checks the 1,000 most common ports unless told otherwise, and the other 997 were closed, so the exposed surface is small but still contains two weak services.

I plan to capture Telnet or FTP traffic in Wireshark in a later exercise to see the plain-text credentials myself.

# 6. Reflection

**How can Nmap help with network security?** A defender can use it to inventory the hosts on a network, find open ports and services that should not be running (like Telnet here), check that firewall rules do what they are supposed to, and confirm that a fix actually closed a port.

**How can a threat actor use it?** Port scanning is usually an early reconnaissance step. An attacker uses it to map the hosts on a network, learn which services and versions they run, and guess the operating system, then chooses an attack to match. Scans with `-A` are noisy and can be spotted in logs and by intrusion detection, which is one way defenders catch this activity early.

# 7. Conclusion

I used the man page to learn that `-A` gives a deep scan (OS, versions, scripts, traceroute) and `-T4` makes it faster. I scanned my VM two ways and found the same three open services each time, two of which, anonymous FTP and Telnet, are unsafe because they are unencrypted. My local network scan found only my own VM. My first remote scan failed because I typed the wrong hostname, which taught me to check the target name before blaming the network. I will update this section after the corrected scan of `scanme.nmap.org`.

# 8. References

- Nmap Reference Guide (man page): <https://nmap.org/book/man.html>
- Cisco Networking Academy, CyberOps Associate, lab 9.3.8: Exploring Nmap.
