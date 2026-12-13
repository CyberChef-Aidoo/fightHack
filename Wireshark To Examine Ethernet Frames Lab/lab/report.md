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

I checked H3 with `ip address` and `netstat -r`. The interface H3-eth0 has the IP address 10.0.0.13/24 and the MAC address 3a:4f:ed:43:6f:99, and the default gateway is 10.0.0.1.

![Figure 2: H3 IP address, MAC address, default gateway and ARP cache check](screenshots/02-h3-network-configuration.png)

## Step 2: Clear the ARP cache and start the capture

I checked the ARP cache with `arp -n` (Figure 2), which listed no entries at that point. My first attempt, `arp -r`, is not a valid option. I then started Wireshark from the H3 terminal with `wireshark &` (`wireshark-gtk` was not found) and selected the H3-eth0 interface.

![Figure 3: Wireshark started on H3, showing the H3-eth0 interface](screenshots/03-wireshark-start.png)

## Step 3: Ping the default gateway from H3

With the capture running, I ran `ping -c 5 10.0.0.1`. All five packets received replies (0% packet loss, TTL 64).

![Figure 4: Ping to the default gateway and the captured packets](screenshots/04-ping-default-gateway.png)

## Step 4: Filter for ICMP traffic

I applied the `icmp` display filter. It shows 10 of the 14 captured packets: five echo requests from 10.0.0.13 and five echo replies from 10.0.0.1. The other four are ARP frames sent after the pings (Figure 4).

![Figure 5: Capture filtered to ICMP](screenshots/05-icmp-filter.png)

## Step 5: Examine the first echo request

The first echo request is a 98-byte frame with source MAC 3a:4f:ed:43:6f:99 (H3) and destination MAC ee:c4:a5:c7:61:e0 (the default gateway). The Type field is 0x0800 (IPv4), visible as the bytes `08 00` in the hex pane. The ICMP section shows Type 8 (echo request), Code 0, identifier 0x3183 and sequence number 1.

![Figure 6: ICMP details of the first echo request](screenshots/06-echo-request-details.png)

## Step 6: Ping the remote server

I started a new capture and pinged the remote server. I first mistyped the address as 172.160.0.40, and the gateway answered "Destination Net Unreachable". The correct command, `ping -c 5 172.16.0.40`, received all five replies with TTL 63.

![Figure 7: Ping to the remote server and the first echo request](screenshots/07-ping-remote-server.png)

## Step 7: Compare the new capture

The destination IP is now 172.16.0.40, but the destination MAC of the request is still ee:c4:a5:c7:61:e0, the default gateway. In the echo reply (frame 8), that MAC is the source and H3's MAC is the destination. The replies arrive with TTL 63 instead of 64, which is consistent with passing through one router.

![Figure 8: Ethernet II header of an echo reply from the remote server](screenshots/08-remote-echo-reply.png)

# 5. Analysis

| Field | Ping to default gateway | Ping to remote server |
|---|---|---|
| Source IP (request) | 10.0.0.13 | 10.0.0.13 |
| Destination IP (request) | 10.0.0.1 | 172.16.0.40 |
| Source MAC (request) | 3a:4f:ed:43:6f:99 | 3a:4f:ed:43:6f:99 |
| Destination MAC (request) | ee:c4:a5:c7:61:e0 | ee:c4:a5:c7:61:e0 |
| Type | 0x0800 (IPv4) | 0x0800 (IPv4) |
| TTL of reply | 64 | 63 |

The destination IP changed with the target, but the destination MAC did not. A MAC address is only used for delivery on the local link. 172.16.0.40 is outside 10.0.0.0/24, so H3 sends the frame to its default gateway, and the router builds a new frame for the next link. The IP addresses stay the same from end to end in this topology.

The 98-byte frame is made up of a 14-byte Ethernet header, a 20-byte IPv4 header, an 8-byte ICMP header and 56 bytes of ping data. Wireshark's length does not include the preamble or FCS.

The ARP frames seen after the gateway ping were unicast exchanges between H3 and the gateway, in which each asked for and confirmed the other's MAC address. No broadcast ARP request appears in these screenshots.

# 6. Reflection

This lab made the difference between Layer 2 and Layer 3 addressing clearer to me. Seeing the same gateway MAC address on traffic for two different IP destinations showed that a frame only has to reach the next hop.

I also learned to check my commands carefully. `arp -r` was not a valid option, and typing 172.160.0.40 instead of 172.16.0.40 produced "Destination Net Unreachable". Reading the error messages helped me find the mistakes.

Next time I would clear the ARP cache with `arp -d` immediately before starting the capture, so that the broadcast ARP request is recorded.

# 7. Conclusion

I captured and examined Ethernet II frames from H3 while pinging the default gateway and a remote server. Both pings to the correct addresses succeeded with no packet loss. The captures showed that the destination MAC address identifies the next device on the local network, while the destination IP address identifies the final host.

# 8. References

- Cisco Networking Academy, CyberOps Associate, lab 8.2.8: Using Wireshark to Examine Ethernet Frames.
