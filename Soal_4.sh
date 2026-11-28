#!/bin/sh
# Soal 4 - Gendo: NAT toward NAT1, IP-independent.
# - matches on the outgoing interface, not an address, so a new NAT1 lease
#   changes nothing (MASQUERADE picks up the current eth1 IP by itself)
# - -s 192.221.0.0/21 restricts translation to internal prefixes; inter-LAN
#   traffic exits other interfaces and keeps its real source address
# - idempotent: -C before -A, safe under init.sh re-runs
set -u

IIF=eth1
PFX=192.221.0.0/21

# default route is managed at boot by 03-Gendo.sh (read live from eth1/DHCP)

iptables -t nat -C POSTROUTING -o "$IIF" -s "$PFX" -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -o "$IIF" -s "$PFX" -j MASQUERADE

# make counters visible for the proof
echo "== NAT rule (counters grow as internal traffic leaves via NAT1) =="
iptables -t nat -L POSTROUTING -nv
