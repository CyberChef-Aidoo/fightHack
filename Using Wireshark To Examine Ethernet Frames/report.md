---
title: "Using Wireshark to Examine Ethernet Frames"
subtitle: "Lab 8.2.8, Cisco Networking Academy CyberOps"
author: "Emmanuel Aidoo"
---

# 1. Objective

I want to understand how an Ethernet II frame is built and how its fields change as traffic moves across a network. In Part 1 I examine the frame header fields. In Part 2 I use Wireshark to capture live traffic from host H3, first to the default gateway and then to a remote server, and compare the frames.

# 2. Environment

| Item | Detail |
|---|---|
| Virtual machine | NetAcad CSE Lab VM, CyberOps Workstation (build 2023-02-10) |
| User | analyst |
| Network emulator | Mininet, started by `cyberops_topo.py` |
| Capture tool | Wireshark |
| Topology | R1 and H4 on the 172.16.0.0/12 side; S1 with H1, H2 and H3 on 10.0.0.0/24 |

# 3. Part 1: Ethernet II frame header fields

An Ethernet II frame is made of six fields. Wireshark does not show the preamble or the FCS, because the network card handles them in hardware.

| Field | Size | Purpose |
|---|---|---|
| Preamble | 8 bytes | Synchronization bits, processed by the NIC |
| Destination address | 6 bytes | Layer 2 address the frame is sent to |
| Source address | 6 bytes | Layer 2 address of the sender |
| Type | 2 bytes | Identifies the upper-layer protocol (0x0800 IPv4, 0x0806 ARP) |
| Data | 46 to 1500 bytes | The encapsulated upper-layer data |
| FCS | 4 bytes | Frame check sequence, used to detect transmission errors |

*Capture analysis of the ARP request: pending.*

# 4. Part 2: Capture and analyze Ethernet frames

## Step 1: Start the topology and examine H3

I started the lab topology from the CyberOps Workstation by running the topology script as the analyst user:

```
sudo ./lab.support.files/scripts/cyberops_topo.py
```

The script builds the Mininet network and prints the topology. Router R1 connects to host H4 and to switch S1, and S1 connects hosts H1, H2 and H3. The output confirms the build steps: adding links, creating the network, and adding hosts H1, H2, H3, H4 and R1. I then opened a terminal window for H3. Its title bar reads "Node: H3 (as superuser)" and the prompt is `[root@secOps analyst]#`.

![Figure 1: Mininet topology started and the H3 terminal open](screenshots/01-topology-started-h3-terminal.png)

*H3 IP address, MAC address and default gateway: pending.*

## Step 2: Clear the ARP cache and start the capture

*Pending.*

## Step 3: Ping the default gateway from H3

*Pending.*

## Step 4: Filter for ICMP traffic

*Pending.*

## Step 5: Examine the first echo request

*Pending.*

## Step 6: Ping the remote server

*Pending.*

## Step 7: Compare the new capture

*Pending.*

# 5. Analysis

*Pending.*

# 6. Reflection

*Pending.*

# 7. Conclusion

*Pending.*

# 8. References

- Cisco Networking Academy, CyberOps Associate, lab 8.2.8: Using Wireshark to Examine Ethernet Frames.
