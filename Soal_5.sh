#!/bin/sh
# Soal 5 - Gendo: lock the front door (NAT1 side).
#
# Policies INPUT and FORWARD -> DROP, then allow exactly four things:
#   (a) replies of connections already tracked
#   (b) internal -> internet (only exit is NAT1)
#   (c) internal -> internal (inter-LAN transit keeps its real source)
#   (d) internal -> Gendo itself
# Plus loopback and DHCP from NAT1, or the lease would expire and eth1 die.
# OUTPUT stays ACCEPT: the router itself may originate traffic.
#
# Idempotent: own chains are flushed before rebuilding, so re-running (init.sh
# at every boot) never duplicates rules. NAT rules from 04-Gendo.sh are in the
# nat table and are untouched here.
set -u

PFX=192.221.0.0/21
UPLINK=eth1

# --- rebuild the filter chains from scratch -------------------------------
iptables -F INPUT
iptables -F FORWARD
iptables -F OUTPUT

# --- (0) loopback ---------------------------------------------------------
iptables -A INPUT -i lo -j ACCEPT

# --- (a) replies of already-tracked connections ---------------------------
iptables -A INPUT   -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# --- DHCP from NAT1 (offer/ack: sport 67 -> dport 68 on the uplink) --------
iptables -A INPUT -i "$UPLINK" -p udp --sport 67 --dport 68 -j ACCEPT

# --- (d) internal -> Gendo itself ----------------------------------------
iptables -A INPUT -s "$PFX" -j ACCEPT

# --- (c) inter-LAN transit, real source preserved -------------------------
iptables -A FORWARD -s "$PFX" -d "$PFX" -j ACCEPT

# --- (b) internal -> internet, leaving only through NAT1 ------------------
iptables -A FORWARD -s "$PFX" -o "$UPLINK" -j ACCEPT

# --- lock the door -------------------------------------------------------
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

echo "== Gendo filter table =="
iptables -S
echo "== NAT (soal 4, untouched) =="
iptables -t nat -S POSTROUTING
