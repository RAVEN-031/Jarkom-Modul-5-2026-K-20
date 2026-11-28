#!/bin/sh
# Soal 2 - Fuyutsuki: static addresses on every router interface + IP forwarding.
# Addresses from the VLSM sheet (gateway = first usable of each subnet; the
# /30 links take the pair in sheet order). Routing is soal 3, NAT is soal 4.
set -u

# /etc/network/interfaces persists (it is outside /root), so it is written for
# the record; the live state is applied with plain `ip` below.
cat > /etc/network/interfaces <<'EOC'
auto lo
iface lo inet loopback

# LAN Switch-Terminal
auto eth0
iface eth0 inet static
    address 192.221.4.65
    netmask 255.255.255.248
# to Gendo
auto eth1
iface eth1 inet static
    address 192.221.4.118
    netmask 255.255.255.252
# to Maya
auto eth2
iface eth2 inet static
    address 192.221.4.149
    netmask 255.255.255.252
# to Toji
auto eth3
iface eth3 inet static
    address 192.221.4.129
    netmask 255.255.255.252
EOC

ip link set lo up
# eth0: LAN Switch-Terminal
ip addr flush dev eth0 2>/dev/null
ip addr add 192.221.4.65/29 dev eth0
ip link set eth0 up
# eth1: to Gendo
ip addr flush dev eth1 2>/dev/null
ip addr add 192.221.4.118/30 dev eth1
ip link set eth1 up
# eth2: to Maya
ip addr flush dev eth2 2>/dev/null
ip addr add 192.221.4.149/30 dev eth2
ip link set eth2 up
# eth3: to Toji
ip addr flush dev eth3 2>/dev/null
ip addr add 192.221.4.129/30 dev eth3
ip link set eth3 up

echo 1 > /proc/sys/net/ipv4/ip_forward 2>/dev/null || sysctl -w net.ipv4.ip_forward=1 >/dev/null
grep -q '^net.ipv4.ip_forward' /etc/sysctl.conf 2>/dev/null || echo 'net.ipv4.ip_forward=1' >> /etc/sysctl.conf

echo "== Fuyutsuki addresses =="
ip -br a
echo "== forwarding =="
cat /proc/sys/net/ipv4/ip_forward
